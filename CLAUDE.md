# NPC Subtitles

Goal: show what NPCs say as text above their heads, in English and Russian, starting with campfire jokes.
0.1.0 is a prototype for one voice set (`stalker_1`) to judge readability and transcription quality.

## Decisions (Expand, 2026-12-22)

- Own display script; Anomaly Subtitles (AntGlobes) has crash reports and grows slower during a session (`docs/notes.md`).
- **MCM:** on/off (on), subtitles at once (3, nearest first), distance (15 m), text size (medium), language (game), debug log (off).
- Hidden when the NPC is not visible (off screen, behind walls) or stops talking: always on.
- **Costly methods approved:** text position every frame, only for texts on screen; one ray per candidate NPC 4 times a
  second, only while they talk within range.
- **Fixed** (constants in `npcsub.script`): check 250 ms, grace 600 ms, length tolerance 60 ms, width, head offset, colors.
- Ukrainian recordings get a Russian and an English translation, no Ukrainian text.
- Texts are our own transcription and translation; no text or code from Anomaly Subtitles is used (it is GPL-3: using any
  means this mod's license must change to GPL-3 and credit the authors).

## Files

- `src/gamedata/scripts/npcsub.script`: everything at runtime (log tag `[NPCSub]`); `npcsub_mcm.script`: MCM page.
- `tools/lines/<voice set>.txt`: the texts (edit here), then `python tools/build_lines.py` writes `npcsub_lines.script` and
  `st_npcsub_lines.xml` (eng + rus, both with both languages). Never edit those by hand.
- `tools/transcribe.py`: speech-to-text draft for new recordings (`docs/notes.md`).
- A text belongs to a file name **and** a length: voice mods replace recordings under the same name.

## Dependencies and conflicts

- Modded exes (`on_phrase_callback`). No required mods. Two sets of subtitles together with Anomaly Subtitles.

## Related installed mods

- Campfire Expanded (ours): most recordings; its songs and extra tracks have no words. Renumbering or replacing its files
  needs new texts here (run `build_lines.py`; it reads the lengths from that mod's `src`).
- 380- Anomaly Subtitles - AntGlobes: same idea, disabled in base GAMMA and in Expand's profiles.
- 305- Dux Characters Kit Voices Pack (disabled): replaces the same joke files; the length check then drops the text.

## Open items

- In-game test of 0.1.0 (`tests.md`).
- Next, after Expand's verdict: other voice sets, long stories, greetings and combat lines (each with its MCM switch).
- Texts of NPCs standing close together may overlap. GitHub repository not created (ask Expand: public or private).
