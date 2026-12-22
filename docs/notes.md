# Notes

## Speech to text

- `D:\Claude Mods\_speech-to-text`: Python venv (`venv`) with faster-whisper and the model `large-v3` (`models`), runs on the
  GPU. `transcribe.py <sounds\characters_voice> <subfolder> <ru|uk|auto> <out.json>`; then correct by hand into
  `tools/lines/<voice>.txt`. Slang needs a second look with a prompt (example: "na tsepuru zheltyavuyu").
- Vanilla recordings: unpack `F:\Anomaly\db\sounds\sounds_voices.db0` with `converter.exe -unpack -xdb` (`SETUP.md`) to
  `external\unpacked\sounds_voices`.

## Findings

- Engine `sound_player.cpp`: the callback name is `<prefix><index + 1>`; the index counts existing files from the bare name,
  then 0 to 63, so a gap in the numbers shifts the name. `npcsub.find_recording` maps it back.
- Vanilla `stalker_1` jokes 1-10 and Campfire Expanded's jokes 1-10 are different jokes under the same names.
- Anomaly Subtitles 0.12.2 (code read, not run): captions of despawned NPCs are created again from queues that are never
  cleared; a new ray every frame per standing NPC (head compared with feet); 51 `SetWndPos` calls per caption and frame.
  Its texts for `stalker_1` jokes belong to the vanilla recordings, so Campfire Expanded's jokes would get the wrong text.
- GAMMA enabled it for 2.5 hours on 2024-09-08 (commits a68583ea3, 3afa7cafc) and gives no reason for disabling it.
