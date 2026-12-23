"""Transcribe all remaining voice sets in one run; identical files once. Can be stopped and started again.

Usage: python transcribe_batch.py <sounds root>/characters_voice <out folder> [--list]
       python transcribe_batch.py --missing <out folder> <find_missing.py tsv> ... [--list]
--missing: only the listed recordings (guitar and harmonica left out), skipping what reports/npcsub_stt has; English
recordings are transcribed as English.
Writes <out>/files.json (recording -> checksum, length) and <out>/stt.jsonl (one transcript per checksum, appended).
Exits with code 3 while the game (AnomalyDX*) runs: the model fills the GPU memory and would make the game stutter.
--list: only files.json and the counts. Silent files (under 0.3 s) are listed, not transcribed.
Environment: D:\\Claude Mods\\_speech-to-text (venv + models), see docs/notes.md.
"""
import collections, glob, hashlib, json, os, re, struct, subprocess, sys, time

ORDER = """stalker_4 bandit_1 bandit_2 bandit_3 bandit_4 stalker_1 killer_1 killer_3 military_1 military_3 dolg_1 dolg_3
freedom_1 freedom_3 csky_1 csky_3 ecolog_1 ecolog_3 build_1 build_3 greh_1 greh_3 monolith_3 woman story
zombied_1 zombied_3""".split()
SKIP = re.compile(r"_pda|/fight/hit|/fight/death|/states/breath|/states/sleep")


def game_runs():
    r = subprocess.run(["tasklist", "/fo", "csv", "/nh"], capture_output=True, text=True, errors="replace")
    return "anomalydx" in r.stdout.lower()


def ogg_length(b):
    i, j = b.find(b"\x01vorbis"), b.rfind(b"OggS")
    return struct.unpack("<q", b[j + 6:j + 14])[0] / struct.unpack("<I", b[i + 12:i + 16])[0]


MISSING = sys.argv[1] == "--missing"
files, first, done = {}, collections.OrderedDict(), set()


def read_done(path):
    """Checksums already in a stt.jsonl; drops a line cut off when a run was stopped."""
    if not os.path.exists(path):
        return
    good = []
    for line in open(path, encoding="utf-8"):
        try:
            done.add(json.loads(line)["hash"])
            good.append(line)
        except ValueError:
            pass
    return good


if MISSING:  # --missing <out folder> <find_missing.py tsv> ...
    ws = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
    mo2 = json.load(open(os.path.join(ws, "workspace.paths.json"), encoding="utf-8-sig"))["mo2"]
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    read_done(os.path.join(ws, "reports", "npcsub_stt", "stt.jsonl"))  # the vanilla sets
    for tsv in [a for a in sys.argv[3:] if a != "--list"]:
        for line in open(tsv, encoding="utf-8"):
            _, _, mod, ms, h, rel = line.rstrip("\n").split("\t")
            if re.search("guitar|harmonica", rel) or h in done or h in first:
                continue
            sounds = (os.path.join(ws, "external", "unpacked", "sounds_voices", "sounds") if mod == "(vanilla)"
                      else os.path.join(mo2, "mods", mod, "gamedata", "sounds"))
            first[h] = (os.path.join(sounds, rel + ".ogg"), rel, int(ms) / 1000)
else:
    root, out = sys.argv[1:3]
    os.makedirs(out, exist_ok=True)
    key = lambda p: [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", p)]
    for voice in ORDER:
        new = n = 0
        for path in sorted(glob.glob(os.path.join(root, "human", voice, "**", "*.ogg"), recursive=True), key=key):
            rel = os.path.relpath(path, root).replace("\\", "/")[:-4]
            if SKIP.search(rel):
                continue
            b = open(path, "rb").read()
            h, sec = hashlib.md5(b).hexdigest(), round(ogg_length(b), 3)
            files[rel] = [h, sec]
            n += 1
            if sec >= 0.3 and h not in first:
                first[h] = (path, rel, sec)
                new += 1
        print("%-11s %5d files, %5d to transcribe" % (voice, n, new), flush=True)
    json.dump(files, open(os.path.join(out, "files.json"), "w", encoding="utf-8"), indent=0)
    print("total %d files" % len(files))
print("%d to transcribe, %.1f h of audio" % (len(first), sum(v[2] for v in first.values()) / 3600))
if "--list" in sys.argv:
    sys.exit()
if game_runs():
    print("game is running, not started")
    sys.exit(3)

import site
for sp in site.getsitepackages():
    for d in glob.glob(os.path.join(sp, "nvidia", "*", "bin")):
        os.add_dll_directory(d)
        os.environ["PATH"] = d + os.pathsep + os.environ["PATH"]
import av
import numpy as np
from faster_whisper import WhisperModel


def decode(path):
    """16 kHz mono float32 (faster-whisper 1.2.1's own decoder does not work with PyAV 19)."""
    rs = av.AudioResampler(format="s16", layout="mono", rate=16000)
    parts = []
    with av.open(path) as c:
        for f in c.decode(audio=0):
            parts += [r.to_ndarray().reshape(-1) for r in rs.resample(f)]
        parts += [r.to_ndarray().reshape(-1) for r in rs.resample(None)]
    return np.concatenate(parts).astype(np.float32) / 32768.0


jsonl = os.path.join(out, "stt.jsonl")
good = read_done(jsonl)
if good is not None:
    open(jsonl, "w", encoding="utf-8").writelines(good)
model = WhisperModel("large-v3", device="cuda", compute_type="int8_float16",
                     download_root=r"D:\Claude Mods\_speech-to-text\models")
checked = time.time()
with open(jsonl, "a", encoding="utf-8") as f:
    for i, (h, (path, rel, sec)) in enumerate(first.items(), 1):
        if h in done:
            continue
        if time.time() - checked > 5:
            checked = time.time()
            if game_runs():
                print("game started, stopped at %d/%d" % (i, len(first)), flush=True)
                sys.exit(3)
        try:
            audio = decode(path)
            lang = model.detect_language(audio)[:2] if MISSING or len(audio) > 5 * 16000 else ("ru", 0)
            english = re.search("/(killer_|isg_custom)", rel) and "campfire_expanded" not in rel  # mostly English voice sets
            used = "en" if MISSING and (lang[0] == "en" and lang[1] > 0.8 or english and lang[0] not in ("ru", "uk")) else "ru"
            segs, info = model.transcribe(audio, language=used, beam_size=5, vad_filter=False,
                                          condition_on_previous_text=False)
            r = {"hash": h, "rel": rel, "length": sec, "language": used, "detected": [lang[0], round(float(lang[1]), 2)],
                 "segments": [[round(s.start, 2), round(s.end, 2), s.text.strip(), round(s.avg_logprob, 2)] for s in segs]}
        except Exception as e:
            print("FAILED", rel, repr(e), flush=True)
            continue
        f.write(json.dumps(r, ensure_ascii=False) + "\n")
        f.flush()
        if i % 100 == 0:
            print("%d/%d %s" % (i, len(first), rel), flush=True)
print("done", flush=True)
