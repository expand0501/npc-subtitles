"""Turn the answers for one voice set into tools/lines/<voice set>.txt (after match_lines.py; never overwrites a block).

Usage: python apply_lines.py <voice set> <stt folder>
Reads <voice set>_reuse.txt, _todo.json and _fix.txt (UTF-8). The fix file answers every entry of _todo.txt by number:
  #12 ~              take the close finished text as it is
  #12 -              no text (cough, laughter, noise)
  #~ 12 15-18        the same for several entries, also "#- 12 15-18"
  #12 = English      the transcript is right; one line per transcript segment, further segments on the next lines
  #12 Russian | English    corrected Russian, same rule
Answers with only "Russian | English" lines (and #12 ~) may have any number of lines: their start times are found by
comparing the words with the transcript. A line starting with "2> " joins that many segments; "@3.5 " sets the start time by hand and uses no segment.
"""
import difflib, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
voice, stt = sys.argv[1:3]
entries = json.load(open(os.path.join(stt, voice + "_todo.json"), encoding="utf-8"))
files = [f for f in json.load(open(os.path.join(stt, "files.json"), encoding="utf-8")) if f.split("/")[1] == voice]
target = os.path.join(HERE, "lines", voice + ".txt")
old = open(target, encoding="utf-8").read() if os.path.exists(target) else ""
have = set(re.findall(r"^== [^|]*\| ([^|]*?) \| vanilla", old, re.M))
blocks, errors = {}, []

for b in open(os.path.join(stt, voice + "_reuse.txt"), encoding="utf-8").read().split("== ")[1:]:
    head, *lines = b.strip().split("\n")
    blocks[head.split(" | ")[1]] = lines

def words(s):
    return re.findall(r"\w+", s.lower().replace("ё", "е"))


def align(texts, segs, sec):
    """Start time of each text: its first words are looked up in the transcript, times inside a segment are estimated."""
    heard = []  # (time, word)
    for i, (t, text) in enumerate(segs):
        end = segs[i + 1][0] if i + 1 < len(segs) else sec - 0.2
        w, total, pos = words(text), max(sum(len(x) + 1 for x in words(text)), 1), 0
        for x in w:
            heard.append((t + (end - t) * pos / total, x))
            pos += len(x) + 1
    mine = [w for t in texts for w in words(t)]
    if not heard or not mine:
        return None
    pairs = {}
    for op, a0, a1, b0, b1 in difflib.SequenceMatcher(None, mine, [h[1] for h in heard], False).get_opcodes():
        for a in range(a0, a1):
            pairs[a] = min(b0 + (a - a0) * max(b1 - b0, 1) // (a1 - a0), len(heard) - 1)
    times, pos = [], 0
    for i, t in enumerate(texts):
        times.append(0 if i == 0 else round(heard[pairs[min(pos, len(mine) - 1)]][0], 2))
        pos += len(words(t))
    return times


answers, cur = {}, None
for raw in open(os.path.join(stt, voice + "_fix.txt"), encoding="utf-8"):
    line = raw.strip()
    m = re.match(r"#([~-]) ([\d -]+)$", line)
    if m:
        for part in m[2].split():
            a, _, b = part.partition("-")
            for k in range(int(a), int(b or a) + 1):
                if k in answers:
                    errors.append("#%d answered twice" % k)
                answers[k] = [m[1]]
        continue
    m = re.match(r"#(\d+)\s+(.*)", line)
    if m:
        cur, line = int(m[1]), m[2]
        if cur in answers:
            errors.append("#%d answered twice" % cur)
        answers[cur] = []
    if line:
        answers[cur].append(line)

for num, e in enumerate(entries, 1):
    a = answers.pop(num, None)
    if a is None:
        errors.append("#%d no answer" % num)
        continue
    if a == ["-"]:
        continue
    segs0, rows = e["items"][0][2], []  # rows: [segment index or None, start, ru, en]
    if a == ["~"]:
        if not e["near"]:
            errors.append("#%d has no close text" % num)
            continue
        rows = [[None, None, l[1], l[2]] for l in e["near"]]
    elif all(" | " in x and x[0] not in "@=" and not re.match(r"\d+> ", x) for x in a):
        rows = [[None, None] + [y.strip() for y in x.split(" | ", 1)] for x in a]
    else:
        pos = 0
        for line in a:
            count, at = 1, None
            m = re.match(r"(\d+)> (.*)", line) or re.match(r"@([\d.]+) (.*)", line)
            if m:
                line = m[2]
                if m[0][0] == "@":
                    count, at = 0, float(m[1])
                else:
                    count = int(m[1])
            if pos + count > max(len(segs0), 1):
                errors.append("#%d more lines than segments" % num)
                break
            if line.startswith("="):
                ru, en = " ".join(s[1] for s in segs0[pos:pos + count]), line[1:].strip()
            elif " | " in line:
                ru, en = [x.strip() for x in line.split(" | ")]
            else:
                errors.append("#%d cannot read: %s" % (num, line))
                break
            rows.append([pos if count else None, at if count == 0 else (segs0[pos][0] if segs0 else 0), ru, en])
            pos += count
        else:
            if pos < len(segs0):
                errors.append("#%d %d of %d segments used" % (num, pos, len(segs0)))
    for rel, sec, segs in e["items"]:
        own = len(segs) == len(segs0)
        scale = 1 if own else sec / e["items"][0][1]
        out, last = [], -1
        auto = align([r[2] for r in rows], segs, sec) if rows and rows[0][1] is None else None
        for i, (seg, at, ru, en) in enumerate(rows):
            t = 0 if i == 0 else auto[i] if auto else round(segs[seg][0] if own and seg is not None else at * scale, 2)
            if not (last < t < sec):
                errors.append("#%d bad time %g in %s" % (num, t, rel))
            if not en or not en.isascii():
                errors.append("#%d English: %s" % (num, en))
            try:
                ru.encode("cp1251")
            except UnicodeEncodeError:
                errors.append("#%d Russian: %s" % (num, ru))
            out.append("%g | %s | %s" % (t, ru, en))
            last = t
        blocks[rel] = out
errors += ["#%d does not exist" % n for n in answers]
if errors:
    print("\n".join(errors))
    sys.exit("%d errors, nothing written" % len(errors))
new = [f for f in files if f in blocks and f not in have]
if not old:
    old = """# NPC Subtitles source text: voice set %s (UTF-8). Format: see stalker_1.txt.
# Russian: our transcription. English: ours, partly reused from our other files, which include text from
# Anomaly Subtitles by AntGlobes, VodoXleb, Lin and tehanow (GPL-3).

""" % voice
elif new:
    old = old.rstrip("\n") + "\n\n"
with open(target, "w", encoding="utf-8", newline="\n") as f:
    f.write(old + "".join("== %s | %s | vanilla\n%s\n" % (r.split("/", 2)[2].replace("/", "_"), r, "\n".join(blocks[r])) for r in new))
print(voice, "%d blocks added, %d were there" % (len(new), len(have)))
