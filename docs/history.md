# NPC Subtitles: test runs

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
