# NPC Subtitles: test runs

## 2026-12-25, 0.6.2, rerun 20261225-184840

Same setup as the run below, runner corrected (lines of other NPCs dropped). Run automatically; not tested by Expand. No
[NPCSub] error line. PASS 1 (`view`), UNCLEAR 3 (`close`, `offscreen`, `car`), FAIL 1 (`front`); 3.9 minutes from RUN BEGIN to RUN END.
Screenshots `reports/shots-npcsub06b`.

- `view`: all 13 checks pass, also "turned away" (the resident stalker was the cause); no text over the PDA (screenshot 185307).
- `offscreen`: all 9 checks pass: down, right, left, head; a full turn: 1031 samples, largest step 3 units, no overlap. UNCLEAR
  only because the runner's own search for open ground found no place. Two of the three test speakers had a text.
- `car` (0.6.1 fix): three texts for three speakers, the car's body in front of one of them. UNCLEAR for the same reason.
- `front`, `close`: setup again (verified for `front`: all speakers on screen; inference for `close`: the save stands on a car, the
  tilt range did not reach). Both setups rewritten afterwards, the search for open ground removed; **not run yet**.
- Still unproven in game: 0.6.1 "in view comes first", 0.6.2 "text stays at the top edge" (offline tests pass).

## 2026-12-25, 0.6.2, autotest run 20261225-183529

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 3 (`trader`, `hud_off`, `corners`), FAIL 4 (`basics`, `front`, `offscreen`, `view`), UNCLEAR 2 (`close`, `car`);
one launch, 6.4 minutes from RUN BEGIN to RUN END. Screenshots `reports/shots-npcsub06`.

- `trader`: the installed `mob_trader.reset_scheme` with a stand-in object: Sidorovich and Forester lines get a text, it
  stays with a silent stand-in and goes 170 to 270 ms after the recording's end. Not the real traders, no trade window.
- `hud_off`: text with `hud_draw 0`, none over the inventory, back after it, none with the option off (also seen on the screenshots).
- `corners`: 2438 samples at the edge with the corners free, none inside; switches off: 988 of 2215 inside.
- `car`: three texts for three speakers from the driver's seat (screenshot 184303). The car's body stood in front of none
  of them, so the 0.6.1 fix itself is not proven.
- `basics` failed only on `lengths`: the known 35 recordings that voice mods replace, the same number as in the runs before.
- `offscreen`, `view`: a resident stalker of the save (`sim_default_stalker_020370`, voice `stalker_1`) muttered within the new
  40 m and his text was counted (verified for `view` from the slot's NPC id; inference for `offscreen` from the log).
- `offscreen`, `turn_slides`: 0 samples, the middle test NPC never had a text at the edge (cause unknown).
- `front`: the save stands on a car in a village; both speakers meant to be behind came out in front (setup, verified:
  screenshot 183925). `close`: the player stands higher than the NPC, the tilt range did not reach him (setup, inference).
- Runner changed afterwards (open ground first, lines of other NPCs dropped); **not run yet**. So 0.6.1 "in view comes first" and
  0.6.2 "text stays at the top edge" are still unproven in game.

## 2026-12-25, 0.5.0 side by side and sliding, autotest run 20261225-080121

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 3 (`offscreen`, `greeting`, `cost`), FAIL 0, UNCLEAR 0; one launch, 2.4 minutes from RUN BEGIN to RUN END.

- `offscreen`: three speakers behind stand side by side, each with an arrow; left, right, above the heads; no overlap in a full turn.
  Screenshots 080354 to 080401: the texts slide along the bottom and up the right side.
- Its check `turn_slides` for jumps measured nothing (0 units: it looked at the wrong slot; runner corrected, not rerun).
  Steady sliding is proven by the unit test (one step per degree), order of the edges by this run.
- `greeting`: text with "Greetings and warnings" on, none with it off.
- `cost` per frame: nobody talks 0.12 us, 1 text 9 us, 6 stacked with names 46 us, 6 at the edge 75 us; with the check 86 us.
- Not covered: walking NPCs (the player turned instead), speakers above the player.
- After this run, second code review: the loop in `free_left` could run forever (game freeze) when a text made way to the left past
  the screen edge, by rounding. Reproduced offline, fixed, unit test added; the built 0.5.0 differs from the tested one only in this.

## 2026-12-25, 0.5.0 with the list for speakers behind, autotest run 20261225-075326

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 2 (`offscreen`, `far`), FAIL 0, UNCLEAR 1 (`greeting`); one launch, 2.4 minutes from RUN BEGIN to RUN END.

- `offscreen`: three different texts (joke, combat, idle): list with one arrow behind, left, right, above the heads. Screenshots
  075533, 075538, 075543, 075548.
- `far`: 0.94 of the distance: small, alpha 159.
- `greeting`: a story character's recording (`bar_barman_hello_3`) played by the sound theme gets its text. The theme did
  not play a second time, so "Greetings and warnings" off is proven by the offline test only.
- Not measured again: frame cost with the list. Not seen: the list above the player.

## 2026-12-25, 0.5.0, autotest run 20261225-074015

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 1 (`cost`), FAIL 2 (`basics`, `offscreen`), UNCLEAR 2 (`far`, `greeting`); one launch, 3.3 minutes from RUN BEGIN to RUN END.

- `basics` FAIL `lengths` only: the 35 known recordings (see 0.3.0).
- `offscreen` FAIL `edge_left`, `edge_right`: test bug (verified: screenshots 074254, 074259 and 074304 show the arrows
  point towards the NPCs; the runner had left and right swapped, corrected). Down, off by default and back above the heads pass.
- `far`: 0.19 of the distance: medium, alpha 255; 0.71: small, alpha 199. The end of the range: no clear line at 13 m
  (place), scenario changed to a shorter range.
- `greeting`: the sound theme never played, it is prepared only for the barman (test bug, corrected). So no story
  character's text has been seen in game yet.
- `cost`, `npcsub_hud:Update` per frame: nobody talks 0.11 us, 1 text 8 us, 5 texts stacked with names 42 us, 5 at the
  edge 47 us; a frame with the 4-times-a-second check 72 us. Average of 2000 calls, standing scene; worst frame and
  frame time with the mod off not measured.
- Seen on screenshots: in two-line texts the first line sits about 5 pixels too far left (the engine counts the space at
  the line break); also in 0.4.0's centered texts by the same cause (inference).
- Not covered: the switches for kinds of lines, the name switch and the strength slider at other values (offline tests only).

## 2026-12-25, 0.4.0 after the review fixes, autotest run 20261225-054428

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 3 (`looks`, `options`, `fight`), FAIL 0, UNCLEAR 0; 4 minutes.

- `looks`: four texts at once, no overlap in 360 meetings, gone afterwards. Screenshots 054607, 054609, 054612, 054617:
  stacked in order, default look, large with the dark shadow, small without outline and shadow.
- `options`: back on after "disabled" and the other language on a real line, both missing in -163246.
- `fight`: ran to its end this time; 23 different fight texts, all 8 list-path lines resolved.
- Not covered: two texts that only just touch and the slot order (offline tests only), a resolution change (not run at
  all in game), "No enemies", combat distance.
- During the run another session changed four files of PDA Expanded; no effect seen on this suite.

## 2026-12-24, 0.4.0 with outline and soft shadow, autotest run 20261224-163246

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 2 (`talk`, `looks`), FAIL 2 (`basics`, `options`).

- `looks`, screenshots 163930, 163935, 163938: outline, light and dark soft shadow without edges or seams, even line
  breaks, names in faction color and gray, combat color on and off, all three text sizes; no overlap.
- `basics` FAIL `lengths` only: the 35 known recordings.
- `options` FAIL: after the "disabled" case the test NPC told no further joke in 6 requests (twice); the runner heard no
  voice line from it, so there was nothing to show. Test NPC, not the mod (inference; same as in 0.1.1). Not covered
  because of it: back on after "disabled", other language on a real line. Both passed in -160848, before the new look.

## 2026-12-24, 0.4.0, autotest run 20261224-160848

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 4 (`talk`, `options`, `crowd`, `looks`), FAIL 2 (`basics`, `fight`), neither from the 0.4.0 changes.

- `looks`: four NPCs close together, names and background on: texts stacked, no overlap in 6 s, gone afterwards.
  Screenshot 161318: names in the loner color, strips fit, combat lines orange. A wrapped text's strip has the full
  text width, wider than its lines.
- `basics` FAIL `lengths` only: the 35 known recordings without words (see 0.3.0).
- `fight` FAIL `alive`: the player was shot dead after 35 s, before the checks (test setup: the runner only heals the
  player). Until then 12 fight texts were shown, orange in the screenshots.
- Not checked: friends-only mode, combat distance and own color off in game (offline tests only); the strip and names
  in the small and large sizes; the fade by eye.

## 2026-12-24, 0.3.0, autotest run 20261224-154858 (death_shout x3)

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. PASS 3, FAIL 0,
UNCLEAR 0; no [NPCSub] error line.

- Three shouts got their text 2.1 to 2.4 s after the engine queued them.
- In the third pass the first shout never started: the shouter was hit and its pain cry (`stalker_3` `fight/hit/hit_1`)
  replaced the queued shout after 2.3 s (verified by the runner's log). The mod dropped the entry correctly.
- The FAIL in -041117 was most likely the same (inference: that log has no reason line). Test bug; the runner now logs
  why a shout was lost and kills the next loner, up to 3.

## 2026-12-24, 0.3.0, autotest runs 20261224-040058 (all), -041117 (view x2, death_shout)

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 8 (`talk`, `options`, `crowd`, `saveload`, `no_mcm`, `story`, `delayed`, `fight`), plus `view` on the
rerun (13/13 twice).

- `basics` FAIL `lengths` only (files, lookup, texts pass): 34 `help/wounded_heavy` and `killer_3` `medkit_2` were
  replaced by recordings with no words to transcribe, so no text (expected, verified by the file list).
  138 `isg_custom` names are not installed in this profile.
- `view` failed in -040058: the NPC's head was off screen (log), probably the test setup (inference); passed twice after.
- `death_shout`: UNCLEAR in -040058 (no shout), FAIL in -041117: the mod matched the shout to its text
  (`stalker_3` `tolls_1`), but the entry was gone 3 s later without being seen. Probable cause: run
  -154858 (above). The display code is unchanged since 0.2.0 apart from the version line.
- Not checked: timing of the new long lines against the voice, wording by ear, `isg_custom` (profile `G.A.M.M.A`).

## 2026-12-24, 0.2.0, autotest runs 20261224-010231, -011437, -011922

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No Lua error from
the mod. Last result of each scenario: PASS 10 (`talk`, `saveload`, `no_mcm`, `story`, `death_shout`, `options`,
`crowd`, `delayed`, `view`), FAIL 2 (`basics`, `fight`), both on missing texts, not on the 0.2.0 fixes.

- Confirmed in game: the four parts of a campfire story (engine names `story1_part_01`..`31`); a queued shout about a
  killed friend shows when audible (2.9 s later); a 4 s delayed line; list-path shouts in a fight (4 of 5).
- `basics` `lengths`: 405 installed recordings differ in length, mostly mercenary ones (voice mods), some in other sets.
- `fight`: the one list-path line without a text was `bandit_3` `threat_close_1`. `bandit_*`, `killer_*` and
  `zombied_*` have no `fight_threat` / `fight_enemy_down` blocks in `tools/lines/` (verified); why is unknown.
- `view` failed once (-011437: no slot visible for the whole scenario, other scenarios in the same launch passed) and
  passed in -010231 (except test bugs) and -011922. Cause unknown; the runner now logs the slot state on a failure.
- Test bugs fixed in the runner: two texts for one file, silent `crowd` lines, distance 3 m still in range, joke
  requests in `view` after `disabled` (now `options`), `delayed` script error.
- Not checked: PDA covering the text by screenshot, walls, level change, readability, wording.

## 2026-12-22, 0.1.1, autotest run 20261222-222248

Same setup as below. PASS 5, FAIL 1 (`view`: 19 checks passed, `pda_hides` failed), UNCLEAR 0; no Lua error from the mod.
Distance (shown line kept, next one hidden), large and small text and the other language passed (by script state).
`pda_hides`: not a visible fault. The screenshot (`shots-npcsub4/222550.jpg`) shows the PDA open and no subtitle over
it; the mod's slot only stays flagged visible underneath (inference). The check is now judged from the screenshot; the
changed runner has not been run.

## 2026-12-22, 0.1.1, autotest run 20261222-220846

Profile `Claude Test`, save `claude_test`, Quark, live link; test NPCs pinned in place. Run automatically.
PASS 5 (`basics`, `talk`, `crowd`, `saveload`, `no_mcm`), FAIL 1 (`view`), UNCLEAR 0; no Lua error from the mod.

`view` passed: turned away, shown line kept out of range, distance return, inventory, disabled hides. Its failures:
- `distance_next_hidden`: test bug (inference): the old text stays one frame by design and the runner counted it.
- `pda_hides`: the PDA did not open (screenshot 221143), so hiding with the PDA is untested.
- disabled return, large and small text, other language: the teller stayed mute after a joke was requested while it was
  still talking (test bug, inference). Untested.

Runner fixed for these three afterwards; not run yet.

## 2026-12-22, 0.1.0, autotest run 20261222-214545

Same profile, save and setup as the run below, with the fixed runner. PASS 2 (`basics`, `no_mcm`), FAIL 4, UNCLEAR 0;
no Lua error from the mod. The failures come mostly from the spawned NPCs walking away (6 to 77 m from the player) or
out of sight (test setup, from the `diag` lines). `crowd`: limits 3 and 1 pass, 6 showed 2 of 5 (inference: NPCs off
screen). `saveload`: the spawned NPC does not exist after the load (no server object; cause unknown).

## 2026-12-22, 0.1.0, autotest run 20261222-205904

Profile `Claude Test`, save `claude_test`, `AnomalyDX11AVX.exe` (Quark), live link. Game language: Russian.
Run automatically; not tested by Expand. Other mods' files changed during the run (other sessions), none of this mod's.

PASS 2 (`basics`, `no_mcm`), FAIL 4 (`talk`, `view`, `crowd`, `saveload`), UNCLEAR 0. No Lua error from the mod.

- `basics`: 37 file names with texts installed, lengths match, lookup right, 432 string ids translated.
- `talk`: shown, follows the head, ends with the voice, death hides, second joke. Screenshot: readable.
  `line_order` failed by a test bug (expected `_en` in a Russian game; verified). `all_lines` 2 of 3: sampling started
  after line 1 (subtitle appeared late; inference: NPC not in clear sight at first).
- `view`: nothing was ever visible, so its "hides" passes prove nothing. A tree stood between the camera and the NPCs
  (screenshot; setup, inference).
- `crowd`: limit and order right for 1 and 6. `max_3` and `nearest_1` failed: check right after turning the camera,
  and NPCs out of sight counted (test bug, inference).
- `saveload`: not visible before the save (as `view`); the NPC was not found 6 s after the load (unknown).

Runner fixed afterwards (clear line of sight, game language, waits); **not run yet**.
Still untested in game: everything in `view` and `saveload`.
