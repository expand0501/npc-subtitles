# NPC Subtitles

Goal: show what NPCs say as text above their heads, in English and Russian, starting with campfire jokes.
Covered: all 29 vanilla voice sets (`tools/lines/`), as Expand asked (2026-12-23).

## Decisions (Expand, 2026-12-22)

- Own display script; Anomaly Subtitles (AntGlobes) has crash reports and grows slower during a session (`docs/notes.md`).
- **MCM:** on/off (on), subtitles at once (3, nearest first), distance (15 m), combat lines (everyone / no enemies / off;
  combat = `fight/`, `alife/`, `states/panic_*`; `help/`, `threat/`, `reactions/` always show, Expand 2026-12-23), their
  distance (15 m) and own color (on, orange), speaker name (off, on its own line above the text) and
  its faction color (on), outline (on; off = thin shadow on one side), soft shadow (off / light / dark; light), text size (medium), language (game), debug log (off).
- 0.4.0 (Expand, 2026-12-24: "add your proposals"): overlapping texts are stacked; the one already on screen keeps its
  place, the later one moves above it (below at the top edge) and goes back only with some room to spare (no hopping). Look chosen from mockups (outline + soft shadow, no box):
  `tools/mockup_background.py`. Long texts get the narrowest width that needs no extra line.
- Always on (2026-12-22): a line starts only if the NPC is visible and in range; once shown it stays until it ends,
  also behind walls or out of range; it keeps its place when a nearer NPC speaks. A queued line waits for its voice. Gone when the NPC stops talking. Off screen nothing is drawn.
- **Costly methods approved:** text position and stacking every frame, only for texts on screen; text color every frame
  during a fade; one ray per candidate NPC 4 times a
  second, only while they talk within range.
- **Fixed** (constants in `npcsub.script`): check 250 ms, longest wait for a queued line 65 s, length tolerance 60 ms, fade 200 ms, width, head offset, colors.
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
- `tools/build_shadow.py` writes the soft shadow texture and its slices (`ui_npcsub_textures.xml`); never edit those by hand.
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

- 0.4.0: autotest passed for the new look and again after the review fixes (`docs/history.md`); by hand: `tests.md`, "New in 0.4.0". ZIP built 2026-12-25, not released.
- Autotest `fight`: the player can be shot dead (the runner only heals them).
- Autotest of 0.2.0 done (`docs/history.md`); by hand: readability, transcription, walls, level change (`tests.md`).
- Bandit, mercenary and zombie sets have no texts for threat and "enemy down" shouts (seen in game for `bandit_3`).
- `view` scenario failed once with no text visible, passed on rerun; cause unknown.
- Every set needs a listening check in game; bandit slang most of all (unclear words were guessed from context).
  `stalker_3`: its `alife/` files are silent.
- Recordings without a text (`tools/find_missing.py <MO2 profile>`, 2026-12-24, profile `Claude Test`): 405 replaced,
  3281 with no entry, 4.6 h distinct; mercenary sets are 281 and 2185 of them (Better Mercs Voices, YankeeGolf).
  Transcribed 2026-12-24 (step 2): 2842 distinct in `reports/npcsub_stt_missing/stt.jsonl` (copy in
  `D:\Claude Mods\npc-subtitles\npcsub_stt_missing`), 2363 English (mercenaries, `isg_custom`), 479 Russian or Ukrainian.
  All translated (2026-12-24): mercenaries (`merc_fix*.txt`) and the other sets (`rest_fix*.txt`, with `isg_custom`)
  in `tools/lines/*_mods.txt` via `tools/voicemod_lines.py`; answers in `reports/npcsub_stt_missing/`, copies in
  `D:\Claude Mods`. 11193 recordings in the built file; the rest are groans, laughter or Whisper's inventions.
  Built, not seen in game, not checked by ear, in 0.3.0. Next: in-game check.
- GitHub repository not created (ask Expand: public or private).
