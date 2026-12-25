"""Texts for what story characters say out loud (traders' greetings, guards), from the game's own captions.

Usage: python scenario_lines.py     (from any folder)
Adds blocks to lines/scenario.txt (never changes one that is there) for every NPC sound of the game's sound themes that
lies in characters_voice/scenario and has a caption in st_closecaption.xml; lists the recordings without a caption.
PDA messages and loudspeakers (type actor, 3d) are left out.
"""
import glob, html, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
WS = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
CONF = os.path.join(WS, "reference", "anomaly-1.5.3", "configs")
VOICES = os.path.join(WS, "external", "unpacked", "sounds_voices", "sounds", "characters_voice")
TARGET = os.path.join(HERE, "lines", "scenario.txt")


def captions(lang):
    t = open(os.path.join(CONF, "text", lang, "st_closecaption.xml"), encoding="cp1251").read()
    return {i.lower(): " ".join(html.unescape(x).split())
            for i, x in re.findall(r'<string id="([^"]+)">\s*<text>(.*?)</text>', t, re.S)}


themes, cur = {}, None
for f in glob.glob(os.path.join(CONF, "misc", "sound", "script_sound*.ltx")):
    for raw in open(f, encoding="cp1251"):
        line = raw.split(";")[0].strip()
        if line.startswith("["):
            cur = themes.setdefault(line[1:line.index("]")], {})
        elif "=" in line and cur is not None:
            k, v = line.split("=", 1)
            cur[k.strip()] = v.strip()

paths = set()
for t in themes.values():
    p = t.get("path", "").replace("\\", "/").lower()
    if t.get("type") == "npc" and "scenario/" in p:
        p = p[p.index("scenario/"):]
        for f in glob.glob(os.path.join(VOICES, p + "*.ogg")):
            if re.fullmatch(re.escape(p.rsplit("/", 1)[1]) + r"\d*\.ogg", os.path.basename(f).lower()):
                paths.add(p.rsplit("/", 1)[0] + "/" + os.path.basename(f)[:-4].lower())

ru, en = captions("rus"), captions("eng")
old = open(TARGET, encoding="utf-8").read() if os.path.exists(TARGET) else (
    "# NPC Subtitles source text: what story characters say out loud (UTF-8). Format: see stalker_1.txt.\n"
    "# Russian and English: the game's own captions (st_closecaption.xml); not compared with the recordings.\n\n")
have, new, missing = set(re.findall(r"^== [^|]*\| ([^|]*?) \|", old, re.M)), [], []
for p in sorted(paths):
    name = p.rsplit("/", 1)[1]
    if name not in ru or name not in en:
        missing.append(p)
    elif ru[name].startswith("["):  # [snores]: no words
        pass
    elif p not in have:
        e = en[name].translate({0x2018: "'", 0x2019: "'", 0x201c: '"', 0x201d: '"', 0x2026: "...", 0x2013: "-", 0x2014: "-"})
        assert e and e.isascii() and ru[name] and "|" not in e + ru[name], (p, e, ru[name])
        new.append("== %s | %s | vanilla\n0 | %s | %s\n" % (p[9:].replace("/", "_"), p, ru[name], e))
open(TARGET, "w", encoding="utf-8", newline="\n").write(old + "".join(new))
print(len(new), "blocks added,", len(have), "were there; no caption:", len(missing))
print("\n".join(missing))
