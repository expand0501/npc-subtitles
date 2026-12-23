# Code review: NPC Subtitles 0.1.1 + uncommitted work

Date: 2026-12-23. Base commit `6eaae35` (0.1.0) plus the uncommitted working tree (0.1.1 and the 29 voice sets).
Profiles checked: `Claude Test` (active), `G.A.M.M.A` (base). Engine source: modded exes baseline 2026.11.27.
Scope: runtime script, MCM page, UI XML, generated lines and strings, `build_lines.py`, unit tests, docs.
Source review with offline tests; nothing was run in game. Status: all findings addressed in 0.2.0 (1-3, 5 in code with
unit tests; 4, 7 documented; 6 by the version and commit). Not yet checked in game.

## Findings

### 1. High: engine sounds with several paths never get a text (verified in source and offline)
[npcsub.script:73](../../src/gamedata/scripts/npcsub.script) `find_recording`
- Trigger: `m_stalker.ltx` gives some engine sounds a comma list, e.g.
  `sound_attack_no_allies = fight\fire\fire_,fight\threat\threat_distant_`. The engine reports the whole list plus one
  position counted over all its files (`sound_player.cpp`, `play` and `CSoundCollection`): `...\fire_,fight\threat\threat_distant_7`.
  The script looks that up as one prefix and finds nothing.
- Affected: `sound_backup`, `sound_detour`, `sound_attack_no_allies`, `sound_attack_allies_single_enemy`,
  `sound_attack_allies_several_enemies`: the usual fight shouts. The values are the same in vanilla, in the base GAMMA
  winner (G.A.M.M.A. NPCs Faster Reactions) and in `gamma-dev2`.
- Consequence: no subtitle and no debug line, because an unknown prefix returns before the `dbg` call.
- Fix: split the name at the commas, put the voice folder of the first path in front of the others, join the file lists in
  order and take the position from the joined list. The engine looks for 100 files per path here (64 for script sounds);
  no vanilla number is above 42, so this makes no difference today.
- Check: a fight with "Debug log" on must show `says ..._fight_attack_...`.

### 2. High: sounds whose path ends in a digit never get a text, including most campfire stories (verified in source and offline)
Same function, pattern `^(.-)(%d+)$`.
- Trigger: the path is a whole file name. `story1_part_1` is reported as `story1_part_11`; the pattern reads it as file 11 of
  `story1_part_`. The engine paths `grenade_1`, `friendly_grenade_1` and `grenade_ready_1` have the same problem.
- Consequence: a campfire story shows a subtitle for `part_0` only (`part_01` happens to resolve); 34 story recordings
  with a text are never shown. Grenade warnings have none either.
- Fix: try the longest number first; if that position has no file, move digits back to the path (`story1_part_1` + `1`).
  In the vanilla files this never picks a wrong recording.
- Findings 1 and 2 together: 799 of the 8206 file names with a text are used by vanilla configs but cannot be shown through
  any of their vanilla users.
- Check: play `strange_story_1_1` on an NPC; add both name forms to the unit tests.

### 3. High: lines the engine delays appear before the voice and are gone when it starts (verified in source and offline)
[npcsub.script:113](../../src/gamedata/scripts/npcsub.script) `on_phrase`, [:171](../../src/gamedata/scripts/npcsub.script) `choose`
- Trigger: the callback fires when a sound is queued, not when it starts. Queued delays: friend killed or wounded 2-3 s
  (`tolls_`, `hit_friend_`), cover fire 3 s, friendly grenade until about 1 s after the blast, idle humming 10-60 s (whether
  the humming action still runs under Anomaly's script schemes is unknown).
- Consequence: the text shows at once. After 500 ms `active_sound_count()` is 0, because it does not count sounds whose start
  time is still ahead, so the entry is deleted. The voice then plays without a text.
- Fix: keep the entry waiting and set `start` when `npc:active_sound_count(true)` first becomes positive; drop it on a new
  phrase, death, or after about 65 s. That is one engine call per waiting NPC, 4 times a second, no extra rays.
  Limit: an unrelated sound of the same NPC could start the text early.
- Check: kill one of a squad near its friends; the text must appear with the shout.

### 4. Medium: almost all mercenary texts are dropped in GAMMA (verified by recording length)
`G.A.M.M.A. Better Mercs Voices` and `8- Better Merc voicelines - YankeeGolf` are enabled in both profiles and replace
these recordings. YankeeGolf's alone mismatch 127 of the 135 `killer_1` and 154 of the 159 `killer_3` texts; it also adds
`killer_4` to `killer_8` and named mercenaries, which have no texts.
- Consequence: the length check works as designed (no wrong text), but mercenaries are nearly silent in subtitles, while
  the readme and the MCM credits say all voice sets of the base game are covered.
- Fix: say so in both readmes now. Texts for the GAMMA mercenary recordings are a separate job.
- Not checked: other installed voice mods.

### 5. Medium: a shown line is cut off when nearer NPCs speak (verified offline)
[npcsub.script:180](../../src/gamedata/scripts/npcsub.script) `choose`
- Trigger: all places ("Subtitles at once") are taken and a nearer, visible NPC starts a line.
- Consequence: the farther text disappears in mid-line and may come back later. This contradicts the decision "once shown it
  stays until it ends"; "nearest first" is the other decision. Most noticeable with a limit of 1.
- Fix: give places to lines already on screen first, then to the nearest new ones. **Expand decides which rule wins.**

### 6. Low: version and docs are behind the code
- The combat option, 28 more voice sets and the license change still carry version 0.1.1, which was already tested in game.
  The next build needs a new number (hard rule 2).
- 35 new files, among them 28 of the 29 `tools/lines/*.txt`, are not in git yet: the texts have no commit to go back to.
- [tests.md](../../tests.md) says only `stalker_1` has texts, and expects no "another recording" near mercenaries (finding 4).
- The unit tests only use simple names and sounds that start at once, so findings 1 to 3 pass unnoticed.

### 7. Low: no subtitles while aiming through a scope or binoculars (verified in source)
`main_hud_shown()` is also false then. Neither the readme nor MCM mentions it. Mention it, or check only the menus.

## Checked and fine

- `npcsub_lines.script` compiles in LuaJIT 2.0.4 (14 ms, about 5 MB of memory). 8220 recordings, 22540 text ids: none
  missing, unused, doubled or empty. The four recordings with equal lengths have the same text.
- The ray ignores both the player and the speaker; rays run only for new lines of NPCs in range.
- HUD is added and removed once per level; nothing is saved; stale NPCs are looked up again by id.
- Existing unit tests: 9 of 9 pass. `mod-check`: 0 errors, 1 warning (Russian text in the `eng` folder, intended).
- About 2100 texts belong to recordings that no vanilla sound config uses (`alife\`, `talk\use\no_*`, `threat\`). They cost
  only memory; other mods may play them.
- 48 lines need fast reading (over 30 characters a second), worst: `stalker_2` joke 10, line 7.

## Offline proof

Five temporary tests on the real script with the unit-test stubs, all failing as described: comma list, path ending in a
digit, delayed start (text too early; no text with the voice), shown line replaced by a nearer NPC. The counts come from a
script that compared all vanilla sound configs with the vanilla recordings.

## Not covered

In-game behavior, readability, the wording of the texts, the speech-to-text and editor tools (`edit_lines.py`, `apply_lines.py`,
`match_lines.py`, `transcribe*.py`, `view_lines.py`), sound paths added by other mods.

## Recommended order

1. Findings 1 and 2 (one rewrite of `find_recording`), then 3, each with unit tests.
2. Finding 5 after the decision; 4 and 7 in the readmes.
3. New version, commit, then an autotest with a fight, a campfire story and a killed squad member.
