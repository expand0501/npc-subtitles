"""Make the page on which Expand and players listen to the lines and correct their texts.

Usage: python make_check_page.py     (from any folder, about half a minute)
Writes reports\\NPC_Subtitles_check_texts.html: one file without any recordings. It plays the lines from the reader's own
sounds_voices.db0 and MO2 mods folder. The reader saves a npcsub_fixes_*.json; apply_fixes.py puts it into lines/*.txt.
Page code: check_page.html. Needs the transcripts in reports\\npcsub_stt* (copies in D:\\Claude Mods\\npc-subtitles) for the
"unsure" marks. A mark goes away when somebody confirmed the text (checked.json, written by apply_fixes.py).
"""
import collections, difflib, glob, hashlib, json, os, re

import voice_archive
from build_lines import ogg_ms

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.dirname(HERE)
WS = os.path.dirname(os.path.dirname(MOD))
VOICES = os.path.join(WS, "external", "unpacked", "sounds_voices", "sounds", "characters_voice")
CE = os.path.join(WS, "mods", "campfire-expanded", "src", "gamedata", "sounds", "characters_voice")
OUT = os.path.join(WS, "reports", "NPC_Subtitles_check_texts.html")


def kind(path):
    """The group of a line, as proposed for the MCM switches."""
    p = "/" + path
    if "/scenario/" in p:
        return "story"
    if re.search(r"/fight/|/alife/|/states/panic_", p):
        return "combat"
    if "/help/" in p:
        return "wounded"
    if re.search(r"/threat/|/states/meet/|/talk/use/|/meet_", p):
        return "meet"
    if re.search(r"/talk/|/reactions/(joke|story)|/human/story/", p):
        return "campfire"
    return "idle"


def norm(s):
    return " ".join(re.findall(r"\w+", s.lower().replace("ё", "е")))


def unsure(path, voice, heard, lines):
    """(0 fine, 1 unsure, 2 very unsure; what the speech recognition heard, if it differs)"""
    segs = [s for s in heard["segments"] if s[2]]
    if not segs:
        return 2, ""
    said = " ".join(s[2] for s in segs)
    low = min(s[3] for s in segs)
    english = heard.get("language") == "en"
    foreign = heard["detected"][0] == "uk" or "campfire_expanded_ua" in path or re.search("[іїєґ]", said.lower())
    same = 1 if foreign else difflib.SequenceMatcher(
        None, norm(said), norm(" ".join(x[2 if english else 1] for x in lines)), False).ratio()
    slang = 0.12 if voice.startswith("bandit") else 0  # Expand: slang is the least certain
    level = 2 if low < -0.6 + slang or same < 0.8 else 1 if low < -0.42 + slang or same < 0.95 else 0
    return level, said if same < 0.999 or foreign else ""


def main():
    trans, mod_hash = {}, {}
    for q in ("npcsub_stt", "npcsub_stt_missing"):
        for line in open(os.path.join(WS, "reports", q, "stt.jsonl"), encoding="utf-8"):
            r = json.loads(line)
            trans.setdefault(r["hash"], r)
    for tsv in glob.glob(os.path.join(WS, "reports", "npcsub-missing-*.tsv")):
        for line in open(tsv, encoding="utf-8"):
            _, _, _, ms, h, rel = line.rstrip("\n").split("\t")
            mod_hash[rel.split("characters_voice/")[1], int(ms)] = h
    checked = {}
    if os.path.exists(os.path.join(HERE, "checked.json")):
        checked = json.load(open(os.path.join(HERE, "checked.json"), encoding="utf-8"))

    recs = []  # [id, voice, path, mod, ms, checksum, lines]
    for src in sorted(glob.glob(os.path.join(HERE, "lines", "*.txt"))):
        voice = os.path.basename(src)[:-4]
        for raw in open(src, encoding="utf-8"):
            line = raw.strip()
            if line.startswith("=="):
                rid, path, origin = [x.strip() for x in line[2:].split("|")]
                mod, _, ms = origin.rpartition("@") if "@" in origin else (origin, "", "")
                h = mod_hash.get((path, int(ms))) if ms else None
                if not ms:
                    f = os.path.join(CE if mod == "ce" else VOICES, path + ".ogg")
                    ms = ogg_ms(f)
                if mod == "vanilla":
                    h = hashlib.md5(open(os.path.join(VOICES, path + ".ogg"), "rb").read()).hexdigest()
                recs.append([voice + "_" + rid, voice, path, mod, int(ms), h, []])
            elif line and not line.startswith("#"):
                recs[-1][6].append([x.strip() for x in line.split(" | ")])

    db = os.path.join(json.load(open(os.path.join(WS, "workspace.paths.json"), encoding="utf-8-sig"))["anomaly"],
                      "db", "sounds", "sounds_voices.db0")
    where = voice_archive.find(db, {r[5]: os.path.join(VOICES, r[2] + ".ogg") for r in recs if r[3] == "vanilla"})

    groups = collections.defaultdict(list)  # the same recording in several voice sets is one entry
    for r in recs:
        tail = r[2].split("/", 2)[-1]
        texts = json.dumps([x[1:] for x in r[6]])
        g = next((g for g in groups[tail, texts] if abs(g[0][4] - r[4]) <= 40 and (g[0][3] == r[3])), None)
        if g:
            g.append(r)
        else:
            groups[tail, texts].append([r])
    items = []
    for g in (g for gs in groups.values() for g in gs):
        rid, voice, path, mod, ms, h, lines = g[0]
        heard = trans.get(h)
        level, said = unsure(path, voice, heard, lines) if heard else (0, "")
        if level and checked.get(rid) == [x[1:] for x in lines]:
            level = 0
        d = {"ids": [r[0] for r in g], "v": sorted({r[1].replace("_mods", "") for r in g}), "t": kind(path), "n": path,
             "s": round(ms / 1000, 1), "l": [[float(a), b, c] for a, b, c in lines], "u": level,
             "a": [0] + where[h] if mod == "vanilla" else [1, "Campfire Expanded" if mod == "ce" else mod, path]}
        if level and said:
            d["h"] = said[:600]
        if heard and heard.get("language") == "en":
            d["g"] = "en"
        elif heard and heard["detected"][0] == "uk" or "campfire_expanded_ua" in path:
            d["g"] = "uk"
        if voice == "scenario":
            d["c"] = 1
        low = min([s[3] for s in heard["segments"]] or [-9]) if heard else 0
        items.append((-level, low, path, d))
    items.sort(key=lambda x: x[:3])
    version = re.search(r"NPC Subtitles ([\d.]+)", open(os.path.join(MOD, "src", "gamedata", "scripts", "npcsub.script"),
                                                        encoding="cp1251").read())[1]
    data = json.dumps({"version": version, "dbsize": os.path.getsize(db), "items": [x[3] for x in items]},
                      ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    page = open(os.path.join(HERE, "check_page.html"), encoding="utf-8").read()
    assert page.count("/*DATA*/null") == 1
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(page.replace("/*DATA*/null", data))
    n = collections.Counter(-x[0] for x in items)
    print("%d recordings, %d entries: %d very unsure, %d unsure; %.1f MB\n%s" % (
        len(recs), len(items), n[2], n[1], os.path.getsize(OUT) / 1e6, OUT))
    print(collections.Counter((x[3]["t"], x[3]["u"]) for x in items))


if __name__ == "__main__":
    main()
