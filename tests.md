# In-game tests, 0.1.0

Setup: enable `NPC Subtitles (Claude live)`, keep Anomaly Subtitles off, MCM "Debug log" on. Campfire Expanded on.
Only NPCs with the voice `stalker_1` have texts; the log names the others as `no text` only for their joke files we know.

1. Sit near a camp with loners until a joke is told: text above the head, in step with the voice, readable.
2. Walk behind a wall or turn away: the text goes away; come back: it returns at the current line.
3. Walk away past 15 m; let combat start: the text ends with the voice.
4. Open inventory / PDA during a joke: no text over the window.
5. MCM: change size, language, count and distance, Apply; every name and hint is text in English and Russian.
6. Save and load during a joke; change the level: no errors, no leftover text.
7. Log: no Lua errors; `is another recording` lines for `stalker_1` mean a voice mod replaced that file.
