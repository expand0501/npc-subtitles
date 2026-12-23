# In-game tests, 0.2.0

Setup: enable `NPC Subtitles (Claude live)`, keep Anomaly Subtitles off, MCM "Debug log" on. Campfire Expanded on.
All vanilla voice sets have texts.

1. Sit near a camp with loners until a joke is told: text above the head, in step with the voice, readable.
2. During a line, step behind a wall: that line stays until it ends and the next one does not appear; come back: the
   current line appears. Turn away and back: the same line is still there.
3. Walk past 15 m: same as behind a wall. Let combat start: the text ends with the voice.
4. Open inventory / PDA during a joke: no text over the window.
5. MCM: change size, language, count and distance, Apply; every name and hint is text in English and Russian.
6. Save and load during a joke; change the level: no errors, no leftover text.
7. Log: no Lua errors; `is another recording` means a voice mod replaced that file (expected for mercenaries in GAMMA).
8. In a fight: `says ..._fight_attack_...` (or backup, detour) in the log and the text above the shouter.
9. A campfire story: every part has a text (`strange_story_1_1`, `story1_part_1`).
10. Kill one of a squad near its friends: the text appears together with the shout, not before.
11. Subtitles at once 1: while a farther NPC's line is on screen, a nearer NPC speaks: the first line stays.

## Automated (`tools\autotest\suites\npcsub.md`)

Covers items 1, 4, 5 (language and size by log/state, not looks) and 6 (save and load; not the level change), plus part of 2 and 3
(turned away, distance). By hand: readability, transcription, walls, combat, level change.

## Combat lines switch

- MCM "Combat lines" off: in a fight no subtitles for shouts, attack or defence calls and panic; wounded help, "lower your
  gun" warnings and jokes still have them. On: all back after the next line. Name and hint are text in both languages.

## Imported voice sets (loners, bandits, mercenaries, military, Duty, Freedom, Clear Sky, ecologists, Sin, build, Monolith, women, storytellers, zombies)

- Near an NPC of each of these factions (idle talk, greeting, joke, a fight; several NPCs to get different voices): the text matches what you hear, in
  Russian and English; long lines change at the right moment; MCM debug log shows no "another recording" (mercenaries excepted).
