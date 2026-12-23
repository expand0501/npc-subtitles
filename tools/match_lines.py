"""Prepare one voice set from the batch transcripts (transcribe_batch.py) and reuse finished texts.

Usage: python match_lines.py <voice set> <stt folder> <sounds root>/characters_voice [<AntGlobes xml folder>]
Writes <stt folder>/<voice set>_reuse.txt: finished blocks (format of tools/lines), and <voice set>_todo.txt: what is left,
one entry per different text, with the closest finished text and AntGlobes' English as hints. Nothing in tools/lines changes.
Reused automatically: an identical recording, or the same transcript (case, punctuation and yo ignored) if the finished
text has one line, or as many lines as the new recording has segments (then with the new recording's times).
"""
import collections, difflib, glob, hashlib, html, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
voice, stt, root = sys.argv[1:4]
xml = sys.argv[4] if len(sys.argv) > 4 else None


def norm(s):
    return " ".join(re.findall(r"\w+", s.lower().replace("ё", "е")))


done_paths, blocks, by_hash = set(), [], {}
for src in sorted(glob.glob(os.path.join(HERE, "lines", "*.txt"))):
    for raw in open(src, encoding="utf-8"):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("=="):
            _, path, origin = [x.strip() for x in line[2:].split("|")]
            blocks.append([])
            if origin == "vanilla":
                done_paths.add(path)
                data = open(os.path.join(root, path + ".ogg"), "rb").read()
                by_hash.setdefault(hashlib.md5(data).hexdigest(), blocks[-1])
        else:
            blocks[-1].append([x.strip() for x in line.split(" | ")])
finished = {}
for b in blocks:
    finished.setdefault(norm(" ".join(l[1] for l in b)), b)

files = json.load(open(os.path.join(stt, "files.json"), encoding="utf-8"))
trans = {}
for line in open(os.path.join(stt, "stt.jsonl"), encoding="utf-8"):
    if line.endswith("\n"):
        r = json.loads(line)
        trans[r["hash"]] = r
hints = {}
if xml:
    for f in glob.glob(os.path.join(xml, "st_as_sub_*%s*.xml" % voice)):
        t = open(f, encoding="cp1251", errors="replace").read()
        for i, v in re.findall(r'<string id="([^"]+)">\s*<text>(.*?)</text>', t, re.S):
            hints[i.lower()] = html.unescape(v).strip()


def hint(rel):
    tail = "_" + rel.split("/", 2)[2].replace("/", "_").lower()
    return next((v for k, v in hints.items() if k.endswith(tail)), "")


reuse, todo, missing, n = [], collections.OrderedDict(), 0, collections.Counter()
for rel, (h, sec) in files.items():
    if rel.split("/")[1] != voice or rel in done_paths or sec < 0.3:
        continue
    if h not in trans and h not in by_hash:
        missing += 1
        continue
    head = "== %s | %s | vanilla" % (rel.split("/", 2)[2].replace("/", "_"), rel)
    segs = [s for s in trans[h]["segments"] if s[2]] if h in trans else []
    text = norm(" ".join(s[2] for s in segs))
    b, kind = by_hash.get(h), "same recording"
    if not b and text and text in finished:
        c, kind = finished[text], "same text"
        if len(c) == 1:
            b = c
        elif len(c) == len(segs):
            b = [["0" if i == 0 else "%g" % segs[i][0], l[1], l[2]] for i, l in enumerate(c)]
    if b:
        n[kind] += 1
        reuse.append("\n".join([head] + [" | ".join(l) for l in b]))
    else:
        todo.setdefault(text or h, []).append((rel, sec, segs, trans[h]["detected"]))
        n["to do"] += 1

keys, out = list(finished), []
short = lambda rel: rel.split("/", 2)[2]
entries = []


def close(text):
    best, key = 0.75, None
    m = difflib.SequenceMatcher(autojunk=False)
    m.set_seq2(text)
    for k in keys:
        if abs(len(k) - len(text)) > 0.4 * max(len(k), len(text)):
            continue
        m.set_seq1(k)
        if m.real_quick_ratio() > best and m.quick_ratio() > best and m.ratio() > best:
            best, key = m.ratio(), k
    return key


for num, (text, items) in enumerate(todo.items(), 1):
    rel, sec, segs, lang = items[0]
    out.append("#%d %s%s %.1fs%s" % (num, short(rel), "".join(" +" + os.path.basename(i[0]) for i in items[1:]), sec,
                                     " {%s}" % lang[0] if lang[0] != "ru" else ""))
    out += ["%g %s%s" % (s[0], s[2], " (?)" if s[3] < -0.6 else "") for s in segs]
    near = close(text) if segs else None
    if near and len(text) < 90:
        out.append(" ~ " + " / ".join(l[1] + " = " + l[2] for l in finished[near]))
    elif near:  # long text: only the words that differ
        w1, w2 = text.split(), near.split()
        diff = [" ".join(w1[a:b]) + ">" + " ".join(w2[c:d])
                for op, a, b, c, d in difflib.SequenceMatcher(None, w1, w2, False).get_opcodes() if op != "equal"]
        out.append(" ~ (%d lines) " % len(finished[near]) + "; ".join(diff))
    elif len(text) < 150 and hint(rel):
        out.append(" AG " + hint(rel))
    entries.append({"items": [[i[0], i[1], [[s[0], s[2]] for s in i[2]]] for i in items],
                    "near": finished[near] if near else None})
for name, rows in (("reuse", reuse), ("todo", out)):
    with open(os.path.join(stt, "%s_%s.txt" % (voice, name)), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(rows) + "\n")
json.dump(entries, open(os.path.join(stt, voice + "_todo.json"), "w", encoding="utf-8"), ensure_ascii=False)
print(voice, dict(n), "different texts to do:", len(todo), "| not transcribed yet:", missing)
