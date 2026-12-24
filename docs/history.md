# NPC Subtitles: test runs

## 2026-12-24, 0.3.0, autotest runs 20261224-040058 (all), -041117 (view x2, death_shout)

Profile `Claude Test`, save `claude_test`, Quark, live link. Run automatically; not tested by Expand. No [NPCSub] error
line. PASS 8 (`talk`, `options`, `crowd`, `saveload`, `no_mcm`, `story`, `delayed`, `fight`), plus `view` on the
rerun (13/13 twice).

- `basics` FAIL `lengths` only (files, lookup, texts pass): 34 `help/wounded_heavy` and `killer_3` `medkit_2` were
  replaced by recordings with no words to transcribe, so no text (expected, verified by the file list).
  138 `isg_custom` names are not installed in this profile.
- `view` failed in -040058: the NPC's head was off screen (log), probably the test setup (inference); passed twice after.
- `death_shout`: UNCLEAR in -040058 (no shout), FAIL in -041117: the mod matched the shout to its text
  (`stalker_3` `tolls_1`), but the entry was gone 3 s later without being seen. Shouter died or was out of sight in the
  firefight (inference, cause unknown). The display code is unchanged since 0.2.0 apart from the version line.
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
