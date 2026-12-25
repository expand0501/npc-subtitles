# In-game tests, 0.4.0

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

## Spanish

- Game language Spanish (with GAMMA's Spanish mod, 343): subtitles and every MCM name and hint are Spanish; look at ¿ ¡ ñ and the accents.
- MCM "Subtitle language" lists only the game's language and English; English works from the next line on.
- Game language English or Russian: nothing changed, the list still has English and Russian.

## New in 0.6.2

- "Speakers out of view" off, crouch about 1.3 m from a talking NPC and look straight ahead: the text stays at the top edge.
  The same with the option on: no arrow while the head is visible.

## New in 0.6.1

- Sit in a car within 10 m of a talking NPC with an open view: the text appears.
- Three NPCs talk behind you, a fourth in front of you starts: it gets a text, the farthest one behind loses its own.

## New in 0.6.0

- Sidorovich: walk up to him the first time, end a trade (with and without a deal): the text appears above his head
  with the voice and ends with it. The same for the Forester when you come and leave.
- `hud_draw 0` in the console: texts still appear, none over the inventory or PDA; MCM "Subtitles with the HUD off" off: none.
- Speakers behind you, turn slowly: no text covers BHS or the minimap. Switch a corner off: texts now go into it.
- MCM > Default: the values of 0.6.0; the new names and hints are text in English and Russian.

## New in 0.5.0

- MCM "Speakers out of view" on: somebody talks behind you: text at the bottom with a down arrow, several speakers side by side; it slides as the speaker walks; turn slowly: it goes to the side,
  then above the head, without flicker.
- A trader (Barkeep, Sidorovich's neighbours, Sakharov): text when you come and when you leave.
- Each switch under "Kinds of lines" off: those lines have no text, all others still do.
- An NPC walks away while telling a joke: the text gets fainter and one size smaller, readable up to the full distance.

## New in 0.4.0

- Several NPCs talking close together: no text covers another; the first one doesn't jump when a second appears.
- Two NPCs side by side whose texts only just touch: the upper text doesn't hop up and down.
- Change the resolution while an NPC talks: text, outline and shadow keep their proportions.
- Text fades in and out; no flash or leftover.
- MCM "Speaker name" on: name above the text in the faction color; "faction color" off: gray.
- Outline on and off; soft shadow off, light, dark: no visible edges or seams, readable against sky, snow and fire, in all
  three text sizes.
- Long texts: two lines of about the same length, no single word on the last line.
- Combat lines are orange and readable; "own color" off: white.
- "Combat lines: distance" 40, "Distance" 10: at 25 m only combat lines have a text.

## Combat lines switch

- MCM "No enemies": in a fight only friends and neutrals have combat subtitles.
- MCM "Combat lines" off: in a fight no subtitles for shouts, attack or defence calls and panic; wounded help, "lower your
  gun" warnings and jokes still have them. On: all back after the next line. Name and hint are text in both languages.

## Imported voice sets (loners, bandits, mercenaries, military, Duty, Freedom, Clear Sky, ecologists, Sin, build, Monolith, women, storytellers, zombies)

- Near an NPC of each of these factions (idle talk, greeting, joke, a fight; several NPCs to get different voices): the text matches what you hear, in
  Russian and English; long lines change at the right moment; MCM debug log shows no "another recording" (mercenaries excepted).
