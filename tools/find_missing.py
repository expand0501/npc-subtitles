"""List the voice recordings of an installed MO2 profile that NPC Subtitles has no text for.

Usage: python find_missing.py <MO2 profile> [<MO2 profile> ...]     (reads the sounds of every enabled mod)
For each characters_voice/human recording the copy the game loads is taken: MO2 overwrite, then the enabled mods by
priority, then the game folder's gamedata, then the unpacked vanilla sounds. It is compared with npcsub_lines.script
the way npcsub.script does it (file name and length, 60 ms). Left out, as in transcribe_batch.py: the SKIP names and
files under 0.3 s; also the music and no_speach folders.
  replaced  a text exists for the name, no variant has this length
  no text   no entry for the name
Writes reports/npcsub-missing-<profile>.tsv (state, voice set, mod, length ms, md5, file path) and prints the counts.
Read only apart from that file.
"""
import collections, hashlib, json, os, re, struct, sys

MOD = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WS = os.path.dirname(os.path.dirname(MOD))
PATHS = json.load(open(os.path.join(WS, "workspace.paths.json"), encoding="utf-8-sig"))
SKIP = re.compile(r"_pda|/fight/hit|/fight/death|/states/breath|/states/sleep")
NOT_SPEECH = ("music", "no_speach")
TOL = 60


def lines_table():
    """(path prefix, file number) -> lengths in ms."""
    table, prefix = {}, None
    for line in open(os.path.join(MOD, "src", "gamedata", "scripts", "npcsub_lines.script"), encoding="cp1251"):
        m = re.match(r'\t\["(.*)"\] = \{\s*$', line)
        if m:
            prefix = m.group(1).replace("\\\\", "/")
            continue
        m = re.match(r'\t\t\["(\d*)"\] = \{', line)
        if m:
            table[prefix, m.group(1)] = [int(x) for x in re.findall(r"len = (\d+)", line)]
    assert table, "no lines read"
    return table


def voice_files(sounds):
    """(path from sounds/ without .ogg, lower case, / separators) -> file, for one gamedata/sounds folder."""
    for folder, _, names in os.walk(os.path.join(sounds, "characters_voice", "human")):
        for name in names:
            if name.lower().endswith(".ogg"):
                path = os.path.join(folder, name)
                yield os.path.relpath(path, sounds).replace("\\", "/").lower()[:-4], path


def winners(profile):
    mo2 = PATHS["mo2"]
    modlist = open(os.path.join(mo2, "profiles", profile, "modlist.txt"), encoding="utf-8-sig").read().splitlines()
    # lowest priority first, later sources replace earlier ones; modlist.txt has the highest priority on top
    sources = [("(vanilla)", os.path.join(WS, "external", "unpacked", "sounds_voices", "sounds")),
               ("(game folder)", os.path.join(PATHS["anomaly"], "gamedata", "sounds"))]
    sources += [(x[1:], os.path.join(mo2, "mods", x[1:], "gamedata", "sounds")) for x in reversed(modlist) if x[:1] == "+"]
    sources.append(("(MO2 overwrite)", os.path.join(mo2, "overwrite", "gamedata", "sounds")))
    files = {}
    for mod, sounds in sources:
        for rel, path in voice_files(sounds):
            files[rel] = (mod, path)
    assert any(mod == "(vanilla)" for mod, _ in files.values()), "no vanilla sounds found"
    return files


def ogg_info(path):
    b = open(path, "rb").read()
    i, j = b.find(b"\x01vorbis"), b.rfind(b"OggS")
    ms = int(struct.unpack("<q", b[j + 6:j + 14])[0] * 1000 / struct.unpack("<I", b[i + 12:i + 16])[0])
    return ms, hashlib.md5(b).hexdigest()


def report(profile, table):
    rows, total, broken, audio = [], collections.Counter(), [], {}
    for rel, (mod, path) in sorted(winners(profile).items()):
        voice = rel.split("/")[2]
        if voice in NOT_SPEECH or SKIP.search(rel):
            continue
        try:
            ms, md5 = ogg_info(path)
        except Exception as e:
            broken.append("%s | %s | %r" % (mod, rel, e))
            continue
        if ms < 300:
            continue
        lens = table.get(re.match(r"^(.*?)(\d*)$", rel).groups())
        if lens and any(abs(n - ms) <= TOL for n in lens):
            total["matched"] += 1
            continue
        state = "replaced" if lens else "no text"
        total[state] += 1
        audio[md5] = ms
        rows.append((state, voice, mod, str(ms), md5, rel))
    os.makedirs(os.path.join(WS, "reports"), exist_ok=True)
    out = os.path.join(WS, "reports", "npcsub-missing-%s.tsv" % re.sub(r"[^\w.-]+", "_", profile))
    with open(out, "w", encoding="utf-8") as f:
        f.writelines("\t".join(r) + "\n" for r in rows)

    print("=== profile %s -> %s" % (profile, out))
    print("matched %d, replaced %d, no text %d; missing: %d distinct files, %.2f h"
          % (total["matched"], total["replaced"], total["no text"], len(audio), sum(audio.values()) / 3600000))
    for title, key in (("by winning mod", 2), ("by voice set", 1)):
        counts = collections.defaultdict(collections.Counter)
        for r in rows:
            counts[r[key]][r[0]] += 1
        print("-- %s: replaced | no text | name" % title)
        for name, c in sorted(counts.items(), key=lambda kv: -sum(kv[1].values())):
            print("%6d | %6d | %s" % (c["replaced"], c["no text"], name))
    print("-- voice set x mod: replaced | no text | voice set | mod")
    pairs = collections.defaultdict(collections.Counter)
    for r in rows:
        pairs[r[1], r[2]][r[0]] += 1
    for (voice, mod), c in sorted(pairs.items()):
        print("%6d | %6d | %s | %s" % (c["replaced"], c["no text"], voice, mod))
    print("unreadable: %d" % len(broken))
    print("\n".join(broken[:20]))


table = lines_table()
for profile in sys.argv[1:]:
    report(profile, table)
