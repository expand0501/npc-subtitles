# Code review: NPC Subtitles 0.4.0 after the fixes (uncommitted)

Date: 2026-12-25. Working tree on `8a81b61` (0.3.0). Follows [2026-12-24-040-review.md](2026-12-24-040-review.md).
Engine source: modded exes baseline 2026.11.27. In-game evidence: autotest 20261225-054428, profile `Claude Test`.
Scope: the fixes of 2026-12-24, the runtime script around them, the generated texts and their table, the Russian readme.
Status: finding 1 fixed in 0.4.0; finding 2 left as a known limit.

No crash, save, cleanup or logic problem found. The three fixes do what they should.

## Findings

### 1. Low: the Russian readme does not say what the mod does (verified)
`src/README_RU.txt` starts with "В этой версии все 29 наборов голосов"; the English one first says "Shows what NPCs say as
text above their heads, in English or Russian". The line was already missing in 0.3.0.
- **Fixed (0.4.0):** the same sentence in Russian under the title.

### 2. Known limit: with four or more texts in one heap, one can still jump now and then (offline simulation)
[npcsub.script:334](../../src/gamedata/scripts/npcsub.script) `free_top`
- 1000 random tight arrangements per row, every NPC swaying 1.5 units, 700 frames each; counted: arrangements where one text
  jumps three times or more after the first 100 frames.

| Texts | Without the fix | With the fix |
|---|---|---|
| 2 | 45 | 0 |
| 3 (default maximum) | 108 | 0 |
| 4 | 225 | 3 |
| 6 | 403 | 3 |

- The arrangements were made tight on purpose; real groups are looser. Not worth more code now.
- Settled by: a crowded campfire with "Subtitles at once" at 6. No jumping seen there is only a hint.

## Checked without a finding
- `free_top`: ends in every case; the side is dropped when a slot is filled again. 60000 random frames with six texts: no overlap.
- `Assign`: every speaker that may be shown gets a slot, also with all six in use.
- Resolution change: the engine sends the callback after it has set the new size and rebuilt its own HUD; our window stays in
  the render list. Traced in source, not run in game.
- The sight ray keeps a list of ignored objects, so both the player and the speaker are ignored.
- Texts are drawn through "%s", so the "60%" in one joke is safe.
- Data: 11193 recordings, 32730 texts, the same in both game languages; none missing, none unused, start times in order. Four
  recordings are listed twice with the same length and the same text (harmless); all other lengths of one file name are
  at least 63 ms apart, more than the 60 ms tolerance.

## Tested
- Unit tests 26 of 26, lint clean, `mod-check` 0 errors (2026-12-24, code unchanged since).
- Autotest `looks`, `options`, `fight`: all passed.

## Not covered
- In game: the three fixed cases, "No enemies", combat distance, resolutions other than 1920x1080, frame cost.
- Whether the texts match the voices: nobody has listened to most of them.
- The tools that only prepare texts (`tools/`) were read in part only.
