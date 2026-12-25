# Changelog

## 1.1.0

- New: Spanish. All subtitles and the MCM page are in Spanish when the game language is Spanish; MCM "Subtitle language" can switch
  the subtitles to English. Translated from the English texts, not checked by a Spanish speaker yet.
- English and Russian texts are the same as in 1.0.0.

## 1.0.0

First public release.

- Subtitles above the heads of NPCs, in English and Russian: campfire jokes and stories (Campfire Expanded's too), talk, greetings,
  idle lines, combat shouts, traders and other story characters. All 29 voice sets of the base game, about 11000 recordings, with most
  recordings that GAMMA's voice mods add or replace.
- Speakers out of view: their text stands at the edge of the screen with an arrow and their name.
- MCM: number of subtitles, distance, kinds of lines, combat lines, look, names, screen corners to keep free, language.
- Many texts come from speech-to-text and nobody has checked them by ear: expect mistakes. `NPC_Subtitles_check_texts.html`
  (separate download, not part of the mod) lets you listen to the lines in a browser and send corrections.
- Since 0.6.2: only the readmes changed.

## 0.6.2

- Fixed: the text of an NPC close to you could vanish, or move to the screen edge with an arrow, while their head was
  still in view (found in a code review, not seen in game).
- The hint of MCM "Subtitles at once" now says which NPCs come first.

## 0.6.1

- Fixed: probably no subtitles while you sat in a vehicle (found in a code review, not seen in game).
- Fixed: NPCs talking behind you could hold all the places, so the one in front of you had no text. Speakers in view now
  come first; a text at the screen edge gives up its place to them.

## 0.6.0

- Fixed: Sidorovich and the Forester had no subtitles. 55 recordings have a text now; Sidorovich's are speech-to-text,
  nobody has checked them by ear. While the trade or dialogue window is open there are still no subtitles.
- MCM "Subtitles with the HUD off" (on): subtitles also with the console command `hud_draw 0`. Before, there were none.
- MCM "Corners to keep free": a switch for each corner of the screen (all on). Texts of speakers out of view never cover a
  free corner; before, a long text could reach into it.
- New defaults: distance 40 m, speakers out of view on, speaker name on, small text. Settings you have already saved stay.
- MCM "Distance" goes up to 50 m.

## 0.5.0

- Traders and other story characters have subtitles for what they say when you come and go (Barkeep, Sakharov, Sultan,
  Nimble, guards and others).
- MCM "Speakers out of view" (off): lines of NPCs beside, behind, above or below you appear at the edge of the screen,
  with an arrow and their name, and slide along it as the speaker moves (name: "Speakers out of view: name", on). A speaker behind a wall gets no text.
- MCM "Kinds of lines": a switch each for campfire jokes and stories, idle talk, greetings and warnings, the wounded (all on).
- MCM "Far texts are fainter" and "Far texts are smaller" (both on); a slider sets how faint (60 % at the full distance).

## 0.4.0

- Subtitles of NPCs who stand close together no longer cover each other: they are stacked.
- Subtitles fade in and out.
- Combat lines are orange (MCM "Combat lines: own color", on).
- MCM "Combat lines" now has three choices: everyone, no enemies, off. They also have their own distance (15 m).
- Letters have a dark outline (MCM "Outline", on), and a soft shadow lies behind the text (MCM "Soft shadow": off, light,
  dark; light).
- MCM "Speaker name" (off): the NPC's name above the text; "Speaker name: faction color" (on).
- Long texts break into lines of about the same length; no single word is left over.
- The MCM page has sections.
- Russian readme: repeated and outdated paragraphs removed.
- Autotest 2026-12-24: the new look and its options work in game (`docs/history.md`).

## 0.3.0

- Subtitles for most recordings that voice mods add or replace: GAMMA's mercenary voice mods (Better Mercs Voices,
  YankeeGolf) and Dux's character kit voices among them. 2973 more recordings, 11193 in total.
- These texts are speech-to-text, corrected from context; nobody has checked them by ear.
- Autotest 2026-12-24: no errors from the mod; `docs/history.md`.

## 0.2.0

- Fixed: the usual fight shouts (backup, detour, attack) had no subtitle.
- Fixed: most campfire stories and the grenade warnings had no subtitle.
- Fixed: lines the engine delays (a friend killed or wounded, cover fire) showed before the voice and vanished when it
  started. The text now waits for the voice.
- Fixed: a nearer speaker could cut off a subtitle already on screen.
- Readmes: GAMMA's mercenary voice mods, and no subtitles through a scope or binoculars.
- Autotest 2026-12-24: the fixes work in game (`docs/history.md`).
- Mercenary, military and Duty voices: `killer_1` (135), `killer_3` (159), `military_1` (236), `military_3` (242), `dolg_1` (365), `dolg_3` (389).
  In total 4278 recordings.
- Freedom, Clear Sky and ecologist voices: `freedom_1` (411), `freedom_3` (411), `csky_1` (373), `csky_3` (373), `ecolog_1` (352),
  `ecolog_3` (354). In total 6552 recordings.
- `build_1` (268), `build_3` (255), Sin voices `greh_1` (296), `greh_3` (309). In total 7680 recordings.
- `monolith_3` (160), `woman` (184), `story` (147), `zombied_1` (29), `zombied_3` (20). All 29 voice sets, 8220 recordings.
- Voice sets `stalker_4` (413 recordings), `bandit_1` (334), `bandit_2` (322), `bandit_3` (336), `bandit_4` (322) and the
  rest of `stalker_1` (284 more: combat, talk, greetings, idle talk).
- Voice set `stalker_3`: 290 recordings (combat, talk, greetings, idle talk, jokes).
- MCM "Combat lines" (on): off hides the texts of fight shouts, attack and defence calls and panic.
- Voice set `stalker_2`: 404 recordings (combat, talk, greetings, idle talk, jokes). English partly from Anomaly
  Subtitles by AntGlobes and co-authors (GPL-3).
- License changed from CC BY-NC-SA 4.0 to GNU GPL version 3.

## 0.1.1

- A line already on screen stays until it ends, also if the NPC goes behind an obstacle or out of range. The next
  line appears only when the NPC is visible and close enough. Offline tests pass. Autotest: all
  checks pass except one on the PDA, which the screenshot shows to be fine (`docs/history.md`).

## 0.1.0

- Prototype: subtitles above NPC heads for the campfire jokes and intros of the voice set `stalker_1` (47 recordings,
  English and Russian).
- MCM: on/off, subtitles at once, distance, text size, language, debug log.
- Autotest 2026-12-22 (`docs/history.md`): 2 of 6 scenarios pass, 4 fail on test setup or test bugs; rerun pending.
