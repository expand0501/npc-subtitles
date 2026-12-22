"""Transcribe NPC voice lines with faster-whisper (draft text; every line is corrected by hand afterwards).

Usage: python transcribe.py <sounds root> <subfolder> <language: ru|uk|auto> <out.json>
Environment: D:\\Claude Mods\\_speech-to-text (venv + models), see docs/notes.md.
"""
import glob, json, os, re, site, sys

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


root, sub, lang, out = sys.argv[1:5]
model = WhisperModel("large-v3", device="cuda", compute_type="int8_float16",
                     download_root=r"D:\Claude Mods\_speech-to-text\models")
key = lambda p: [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", p)]
res = {}
for path in sorted(glob.glob(os.path.join(root, sub, "**", "*.ogg"), recursive=True), key=key):
    segs, info = model.transcribe(decode(path), language=None if lang == "auto" else lang, beam_size=5, vad_filter=False,
                                  condition_on_previous_text=False)
    rel = os.path.relpath(path, root).replace("\\", "/")[:-4]
    res[rel] = {"length": round(info.duration, 2), "language": info.language,
                "segments": [[round(s.start, 2), round(s.end, 2), s.text.strip(), round(s.avg_logprob, 2)] for s in segs]}
    print(rel, info.language, flush=True)
json.dump(res, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
