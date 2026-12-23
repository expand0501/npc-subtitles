# NPC Subtitles

Goal: show what NPCs say as text above their heads, in English and Russian, starting with campfire jokes.
Covered: all 29 vanilla voice sets (`tools/lines/`), as Expand asked (2026-12-23).

## Decisions (Expand, 2026-12-22)

- Own display script; Anomaly Subtitles (AntGlobes) has crash reports and grows slower during a session (`docs/notes.md`).
- **MCM:** on/off (on), subtitles at once (3, nearest first), distance (15 m), combat lines (on: `fight/`, `alife/`,
  `states/panic_*`; `help/`, `threat/`, `reactions/` always show, Expand 2026-12-23), text size (medium), language (game), debug log (off).
- Always on (2026-12-22): a line starts only if the NPC is visible and in range; once shown it stays until it ends,
  also behind walls or out of range; it keeps its place when a nearer NPC speaks. A queued line waits for its voice. Gone when the NPC stops talking. Off screen nothing is drawn.
- **Costly methods approved:** text position every frame, only for texts on screen; one ray per candidate NPC 4 times a
  second, only while they talk within range.
- **Fixed** (constants in `npcsub.script`): check 250 ms, longest wait for a queued line 65 s, length tolerance 60 ms, width, head offset, colors.
- Ukrainian recordings get a Russian and an English translation, no Ukrainian text.
- License: GPL-3 (Expand, 2026-12-22), so texts from Anomaly Subtitles (AntGlobes, GPL-3) may be used. When the first are
  added: credit AntGlobes, VodoXleb, Lin and tehanow in the readmes, keep their notices and say what we changed.
  Done: readmes and the header of `tools/lines/stalker_2.txt` and `stalker_3.txt` carry the
  credit (`stalker_3` reuses lines of `stalker_2`).
- All sets but the `stalker_1` jokes (2026-12-23): breaths, laughter, sleep mumbling, pain and death cries have no text; `_pda` recordings are left out.
  Russian is our speech-to-text, corrected from context only (nobody listened); start times of long lines too.

## Files

- `src/gamedata/scripts/npcsub.script`: everything at runtime (log tag `[NPCSub]`); `npcsub_mcm.script`: MCM page.
- `tools/lines/<voice set>.txt`: the texts (edit here), then `python tools/build_lines.py` writes `npcsub_lines.script` and
  `st_npcsub_lines.xml` (eng + rus, both with both languages). Never edit those by hand.
- `tools/edit_lines.py <voice set>`: edit the texts in the browser (saves the txt and builds); `view_lines.py`: read-only
  page in `reports\`.
- `tools/transcribe.py`: speech-to-text draft for new recordings (`docs/notes.md`). For the vanilla sets:
  `transcribe_batch.py` (all sets, done), `match_lines.py` (reuse), `apply_lines.py` (answers to txt); steps in `docs/notes.md`.
- Never regenerate or overwrite an existing `tools/lines/*.txt` (hand edits by Expand); `apply_lines.py` only adds blocks.
- A text belongs to a file name **and** a length: voice mods replace recordings under the same name.

## Dependencies and conflicts

- Modded exes (`on_phrase_callback`). No required mods. Two sets of subtitles together with Anomaly Subtitles.

## Related installed mods

- Campfire Expanded (ours): most recordings; its songs and extra tracks have no words. Renumbering or replacing its files
  needs new texts here (run `build_lines.py`; it reads the lengths from that mod's `src`).
- 380- Anomaly Subtitles - AntGlobes: same idea, disabled in base GAMMA and in Expand's profiles.
- 305- Dux Characters Kit Voices Pack (disabled): replaces the same joke files; the length check then drops the text.

## Open items

- In-game test of 0.2.0 (`tests.md`); not run. Autotest of 0.1.1: done (`docs/history.md`); by hand: readability, transcription, walls, combat, level change.
- Every set needs a listening check in game; bandit slang most of all (unclear words were guessed from context).
  `stalker_3`: its `alife/` files are silent.
- No texts for GAMMA's mercenary recordings (Better Mercs Voices, YankeeGolf); a separate job.
- Texts of NPCs standing close together may overlap. GitHub repository not created (ask Expand: public or private).
