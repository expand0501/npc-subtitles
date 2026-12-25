# NPC Subtitles

Goal: show what NPCs say as text above their heads, in English, Russian and Spanish, starting with campfire jokes.
Covered: all 29 vanilla voice sets (`tools/lines/`), as Expand asked (2026-12-23).

## Decisions (Expand, 2026-12-22)

- Own display script; Anomaly Subtitles (AntGlobes) has crash reports and grows slower during a session (`docs/notes.md`).
- **MCM:** on/off (on), subtitles at once (3, nearest first), distance (40 m, up to 50), combat lines (everyone / no enemies / off;
  combat = `fight/`, `alife/`, `states/panic_*`; `help/`, `threat/`, `reactions/` always show, Expand 2026-12-23), their
  distance (15 m) and own color (on, orange), speaker name (on, on its own line above the text) and
  its faction color (on), outline (on; off = thin shadow on one side), soft shadow (off / light / dark; light), text size (small), language (game), debug log (off).
- 0.4.0 (Expand, 2026-12-24: "add your proposals"): overlapping texts are stacked; the one already on screen keeps its
  place, the later one moves above it (below at the top edge) and goes back only with some room to spare (no hopping). Look chosen from mockups (outline + soft shadow, no box):
  `tools/mockup_background.py`. Long texts get the narrowest width that needs no extra line.
- 0.5.0 (Expand, 2026-12-25), all **MCM**: a switch per kind of line (campfire, idle, meet = greetings, warnings and story
  characters, wounded; all on; `KINDS` in `npcsub.script`); speakers out of view (on since 0.6.0): text at the screen edge with an arrow (down = behind) and the name (own switch, on);
  speakers behind or above stand side by side, each with an arrow (mockup A, `tools/mockup_behind.py`; the list B was built, then dropped); the text
  slides along the border with its speaker's direction (`along_edge`);
  far texts fainter, far texts smaller (both on). Not wanted: finer text size, loudspeakers, scopes. Strength at the
  full distance: slider, 60 %. **Fixed:** smaller from about half of it. The engine has only fixed fonts (Letterica 16, 18, 25), no scaling.
- 0.6.0 (Expand, 2026-12-25): defaults from Expand's MCM screenshots. **MCM:** "Subtitles with the HUD off" (`no_hud`, on: also with `hud_draw 0`;
  still none in windows, scopes or when a script hides the HUD); four corner switches (`free_*`, all on; off = texts at the edge may use
  that corner; texts above heads are not affected). **Fixed:** corner size (`CORNER_*`). Dropped: texts curving around the corners, reading the HUD's position.
- Sidorovich and the Forester are the engine's `CAI_Trader`: no `on_phrase_callback`, and `active_sound_count` is a script error on
  them. `follow_traders` wraps `mob_sound.pick_sound_from_set` and `mob_trader.mob_trader.reset_scheme`; the text ends by its length.
- 0.6.1 (Expand, 2026-12-25, **fixed**): speakers in view come before texts at the screen edge, which give up their place when
  none is free (`in_view`); among speakers of the same sort a shown text keeps its place. The player's car is ignored by the ray.
- A speaker behind a wall gets no text, also out of view (Claude's choice, told Expand).
- Always on (2026-12-22): a line starts only if the NPC is visible and in range; once shown it stays until it ends,
  also behind walls or out of range; it keeps its place when a nearer NPC speaks. A queued line waits for its voice. Gone when the NPC stops talking. Off screen nothing is drawn unless "Speakers out of view" is on.
- **Costly methods approved:** text position and stacking every frame, only for texts on screen; text color every frame
  during a fade; one ray per candidate NPC 4 times a
  second, only while they talk within range.
- **Fixed** (constants in `npcsub.script`): check 250 ms, longest wait for a queued line 65 s, length tolerance 60 ms, fade 200 ms, width, head offset, colors.
- Spanish (Expand, 2026-12-26): translated from the English texts by Claude, not checked in game or by a Spanish speaker. Folder `text/spa`,
  Windows-1252. Only in a game set to Spanish (`npcsub_game_language` = `es`); there MCM offers no Russian, the font lacks its letters.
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
  `st_npcsub_lines.xml` (eng + rus, both with both languages; spa with Spanish and English). Never edit those by hand.
- `tools/spanish.txt`: the Spanish text of each distinct English one (`English | Spanish`). After changing an English text change its key here;
  `build_lines.py` names lines without Spanish (they show English).
- `tools/build_shadow.py` writes the soft shadow and arrow textures and their slices (`ui_npcsub_textures.xml`); never edit those by hand.
- `tools/edit_lines.py <voice set>`: edit the texts in the browser (saves the txt and builds); `view_lines.py`: read-only
  page in `reports\`.
- `tools/make_check_page.py` (page code `check_page.html`, `voice_archive.py`): writes `reports\NPC_Subtitles_check_texts.html`,
  one file for Expand and players to listen, confirm and correct; it contains no recordings, it plays them from the reader's own game.
  `tools/apply_fixes.py` shows a returned `npcsub_fixes_*.json`, `--apply` writes it to `lines/` (and `checked.json`).
- `tools/transcribe.py`: speech-to-text draft for new recordings (`docs/notes.md`). For the vanilla sets:
  `transcribe_batch.py` (all sets, done), `match_lines.py` (reuse), `apply_lines.py` (answers to txt); steps in `docs/notes.md`.
- Never regenerate or overwrite an existing `tools/lines/*.txt` (hand edits by Expand); `apply_lines.py` only adds blocks.
- A text belongs to a file name **and** a length: voice mods replace recordings under the same name.

## Dependencies and conflicts

- Modded exes (`on_phrase_callback`). Vanilla `mob_trader.script`, `mob_sound.script` (no installed mod ships or patches them, 2026-12-25). No required mods. Two sets of subtitles together with Anomaly Subtitles.

## Related installed mods

- Campfire Expanded (ours): most recordings; its songs and extra tracks have no words. Renumbering or replacing its files
  needs new texts here (run `build_lines.py`; it reads the lengths from that mod's `src`).
- 380- Anomaly Subtitles - AntGlobes: same idea, disabled in base GAMMA and in Expand's profiles.
- 305- Dux Characters Kit Voices Pack (disabled): replaces the same joke files; the length check then drops the text.

## Open items

- **1.1.0 released 2026-12-26**: Spanish added, not seen in game. GAMMA's Spanish mod (343) selects the font set `_cent`, which has other
  letters in place of ¿ ¡ ñ (rendered from the vanilla font textures, not seen in game); `_west` has them all. By hand: `tests.md`, "Spanish".

- **1.0.0 released 2026-12-25** (first public release, repository public; Expand). Same code as 0.6.2. The release also carries
  `NPC_Subtitles_check_texts.html` as a separate file (Expand); run `make_check_page.py` again for each release that changes texts.
- Campfire Expanded: 444 of its 446 voice recordings have a text (2026-12-25); missing: `campfire_expanded_ua/intro_joke_3` of `freedom_1` and `freedom_3` (1.2 s each).
- 0.4.0: autotest passed for the new look and again after the review fixes (`docs/history.md`); by hand: `tests.md`, "New in 0.4.0". ZIP built 2026-12-25.
- Autotest `fight`: the player can be shot dead (the runner only heals them).
- Autotest of 0.2.0 done (`docs/history.md`); by hand: readability, transcription, walls, level change (`tests.md`).
- Bandit and mercenary `fight/threat`, `enemy_down`, `enemy_hit`, `fire`, `threat/`: the vanilla recordings are silent
  placeholders, zombies have none (checked 2026-12-25); nothing to write. Voice mods' versions have texts.
- 0.6.2 ZIP built 2026-12-25 (both findings of the 0.6.1 review). Autotests 20261225-183529 and -184840: all of
  0.6.x seen working except `front` (0.6.1, in view first) and `close` (0.6.2): test setup, rerun needed (`docs/history.md`). By hand: `tests.md`, "New in 0.6.2".
- 0.6.1 ZIP built 2026-12-25 (review fixes), fixes not proven in game. By hand: `tests.md`, "New in 0.6.1".
- 0.6.0 ZIP built 2026-12-25: unit tests, one review and the autotest above done. By hand: `tests.md`, "New in 0.6.0".
- Sidorovich (`tools/lines/trader.txt`): 49 texts, speech-to-text, nobody listened.
- 0.5.0 ZIP built 2026-12-25: unit tests and two reviews done. Autotests 20261225-074015, -075326 and -080121 fine (`docs/history.md`).
  By hand: `tests.md`, "New in 0.5.0".
- Story characters (`tools/lines/scenario.txt`): 113 texts are the game's own captions; 45 are speech-to-text nobody checked by ear.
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
- GitHub repository: `expand0501/npc-subtitles`, public (Expand, 2026-12-25).
