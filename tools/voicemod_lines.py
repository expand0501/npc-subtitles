"""Texts for recordings that voice mods add or replace (after find_missing.py and transcribe_batch.py --missing).

Usage: python voicemod_lines.py todo <name> <voice set prefix> [prefix to leave out]     e.g. todo merc killer_, todo rest "" killer_
       python voicemod_lines.py apply <name>
todo  writes reports/npcsub_stt_missing/<name>_todo.txt (one numbered entry per different transcript) and _todo.json.
apply reads <name>_fix*.txt there and adds blocks to lines/<voice set>_mods.txt (never changes a block that is there).
Answers, one per line: "12|Russian" (the English transcript is right), "12|Russian|English", "12|-" (no words).
A long entry shows its segments with " || "; answer with as many parts, joined the same way, or with one.
A block header is "== <id> | <recording> | <mod or ce/vanilla>@<length in ms>".
"""
import collections, glob, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
WS = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
STT = os.path.join(WS, "reports", "npcsub_stt_missing")
JUNK = re.compile(r"DimaTorzok|Продолжение следует|^СМЕХ$|(.)\1{15}|Субтитры")


def entries(prefix, skip=None):
    """text key -> {segments, language, low, group, recordings: [(voice, rel, origin, ms)]}"""
    trans = {}
    for path in (os.path.join(STT, "stt.jsonl"), os.path.join(WS, "reports", "npcsub_stt", "stt.jsonl")):
        for line in open(path, encoding="utf-8"):
            r = json.loads(line)
            trans.setdefault(r["hash"], r)
    out, seen = {}, collections.defaultdict(list)
    for tsv in sorted(glob.glob(os.path.join(WS, "reports", "npcsub-missing-*.tsv")), key=lambda p: "G.A.M" in p):
        for line in open(tsv, encoding="utf-8"):
            _, voice, mod, ms, h, rel = line.rstrip("\n").split("\t")
            ms = int(ms)
            if not voice.startswith(prefix) or (skip and voice.startswith(skip)) or re.search("guitar|harmonica", rel) or h not in trans:
                continue
            if any(abs(n - ms) <= 60 for n in seen[rel]):
                continue
            segs = [s for s in trans[h]["segments"] if s[2] and not JUNK.search(s[2])]
            if not segs:
                continue
            seen[rel].append(ms)
            if len(segs) > 1 and sum(len(s[2]) for s in segs) <= 80:
                segs = [[0, segs[-1][1], " ".join(s[2] for s in segs), min(s[3] for s in segs)]]
            key = " ".join(re.findall(r"\w+", " ".join(s[2] for s in segs).lower())) or h
            e = out.setdefault(key, {"segments": segs, "language": trans[h].get("language", "ru"),
                                     "low": min(s[3] for s in segs) < -0.6,
                                     "group": rel.split("/", 3)[-1].rsplit("/", 1)[0], "recordings": []})
            origin = "ce" if mod.startswith("Campfire Expanded") else "vanilla" if mod == "(vanilla)" else mod
            e["recordings"].append((voice, rel.split("characters_voice/")[1], origin, ms,
                                    [s[0] for s in trans[h]["segments"] if s[2] and not JUNK.search(s[2])]))
    return out


def todo(name, prefix, skip=None):
    items = sorted(entries(prefix, skip).values(), key=lambda e: e["group"])
    group, rows = None, []
    for i, e in enumerate(items, 1):
        if e["group"] != group:
            group = e["group"]
            rows.append("## " + group)
        rows.append("%d%s%s %s" % (i, "" if e["language"] == "en" else " {ru}", " ?" if e["low"] else "",
                                   " || ".join(s[2] for s in e["segments"])))
    open(os.path.join(STT, name + "_todo.txt"), "w", encoding="utf-8").write("\n".join(rows) + "\n")
    json.dump(items, open(os.path.join(STT, name + "_todo.json"), "w", encoding="utf-8"), ensure_ascii=False)
    print(len(items), "entries,", sum(len(e["recordings"]) for e in items), "recordings,", len("\n".join(rows)), "chars")


def apply(name):
    items = json.load(open(os.path.join(STT, name + "_todo.json"), encoding="utf-8"))
    answers, errors = {}, []
    for path in sorted(glob.glob(os.path.join(STT, name + "_fix*.txt"))):
        for line in open(path, encoding="utf-8"):
            if line.strip():
                num, *parts = [x.strip() for x in re.split(r"(?<!\|)\|(?!\|)", line.strip())]  # one | only, || joins segments
                if int(num) in answers:
                    errors.append("#%s answered twice" % num)
                answers[int(num)] = parts
    blocks = collections.defaultdict(list)
    for num, e in enumerate(items, 1):
        a = answers.pop(num, None)
        if a is None:
            errors.append("#%d no answer" % num)
            continue
        if a == ["-"]:
            continue
        own = [s[2] for s in e["segments"]]
        ru = [x.strip() for x in a[0].split("||")]
        en = [x.strip() for x in a[1].split("||")] if len(a) > 1 else own if e["language"] == "en" else []
        if len(ru) == 1 and len(en) > 1:
            en = [" ".join(en)]
        if len(ru) != len(en) or len(ru) not in (1, len(own)):
            errors.append("#%d parts: %d Russian, %d English, %d segments" % (num, len(ru), len(en), len(own)))
            continue
        for x in en:
            if not x or not x.isascii():
                errors.append("#%d English: %s" % (num, x))
        for x in ru:
            try:
                x.encode("cp1251")
            except UnicodeEncodeError:
                errors.append("#%d Russian: %s" % (num, x))
        for voice, rel, origin, ms, starts in e["recordings"]:
            if len(ru) > 1 and len(starts) != len(ru):
                starts = [s[0] for s in e["segments"]]
            times = [0] + [round(min(t, ms / 1000 - 0.3), 2) for t in starts[1:len(ru)]]
            if any(a >= b for a, b in zip(times, times[1:])):
                errors.append("#%d times %s in %s" % (num, times, rel))
            rid = "%s_%d" % (rel.split("/", 2)[2].replace("/", "_"), ms)
            blocks[voice].append((rel, "== %s | %s | %s@%d\n%s" % (rid, rel, origin, ms, "".join(
                "%g | %s | %s\n" % row for row in zip(times, ru, en)))))
    errors += ["#%d does not exist" % n for n in answers]
    if errors:
        print("\n".join(errors[:60]))
        sys.exit("%d errors, nothing written" % len(errors))
    for voice, new in sorted(blocks.items()):
        target = os.path.join(HERE, "lines", voice + "_mods.txt")
        old = open(target, encoding="utf-8").read() if os.path.exists(target) else (
            "# NPC Subtitles source text: voice set %s, recordings of voice mods (UTF-8). Format: see stalker_1.txt;\n"
            "# the third header field is <mod>@<length in ms>. Speech-to-text, not checked by ear.\n\n" % voice)
        have = set(re.findall(r"^== (\S+)", old, re.M))
        add = [b for _, b in sorted(new) if b.split()[1] not in have]
        with open(target, "w", encoding="utf-8", newline="\n") as f:
            f.write(old + "".join(add))
        print(voice, len(add), "blocks added,", len(have), "were there")


if sys.argv[1] == "todo":
    todo(*sys.argv[2:5])
else:
    apply(sys.argv[2])
