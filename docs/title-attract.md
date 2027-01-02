# Title idle attract reel (retired)

**Owner direction, Jan 2, 2027:** remove prerecorded idle scenes; retain the native, continuously rendered cliffside title. The original six-second motion-test asset is preserved as source history, but its CanvasLayer is detached and excluded from all three export presets. The following is historical evidence, not active behavior.

Owner request, Dec 22, 2026: "Maybe put that on the title screen if you don't click anything for a minute." The clip is the six-second continuous 3D Stiffles and Larry hut acting test, not either of the rejected still-art montage videos.

- After the ordinary title introduction is complete, 60 seconds of meaningful inactivity on the main title menu plays the reel once. When it finishes or receives input, the title resumes and the idle clock resets. Subsequent idle periods can replay it.
- Keyboard, controller button/axis movement, mouse, touch and Android Back notification wake it. The dismissing event and short duplicate-emulation guard are consumed, so the wake does not select New Game, change seats or activate a button. Controller drift below 0.50 does not wake it.
- No playback over Settings, Host/Join, save pickers, in-progress update stages, startup, gameplay, unfocused window or when Intro Film is disabled / `--no-film` is passed. The existing title music is paused and resumes from its prior state; the underlying title theater SubViewport stops drawing while covered. The clip uses the Music bus (Master fallback), is letterboxed rather than stretched, and has a decoder-stall escape which disables further attempts if playback cannot progress.
- Integration: `scenes/main.tscn` adds a separate CanvasLayer using `scripts/title_attract.gd`. No changes to Claude's claimed menu/save/update scripts, no other gameplay changes, and no release or tag.

## Asset and provenance

`assets/video/title_attract.ogv` is original rendered footage of the game's existing Stiffles and Larry rigged models, animated using the game's own actions, with original staged hut geometry, existing game textures/props and existing game sound cues. No external AI video service or still image panels are used. Existing original SFX credits remain in `assets/sfx/CREDITS.md` and the game sound assets. Converted from the 6-second owner-reviewed motion-test MP4 with FFmpeg VP3/Theora video and Vorbis audio, 1280x720, 24 fps, 48 kHz stereo, 4,457,045 bytes (container duration 6.016 seconds). Godot's built-in Theora support avoids a third-party runtime dependency. MP4 SHA-256 5747e2c9c6f99c86f01fa44f5c1a427534f8865fc9a7e1a2566785ea4c3fde98; OGV SHA-256 8ebd5b6c6381458b6772589f8c16aee5545dfb8de6403b182d6c6f347794270f.

## QA

- Clean isolated Godot 4.8 fixture: **34/34**, actual OGV playback and natural completion (no stall fallback), exact 60-second accumulation, title song pause/restoration, viewport, all input pathways and consuming wake input, small stick drift, save/settings/other title modal/update/gameplay/disabled-film guard conditions.
- Native live Main test `tests/title_attract_qa.gd`: **18/18** on the preserved playable title snapshot using the identical current `cliffside_title.gd` and current-compatible title interface; current main source was inspected for scene, menu properties, save setting and export presets. Verified actual title song, focus and seats, no premature New Game, normal following keyboard input, modal guards, controller and touch wake and real video completion. This is not a full test of Claude's latest rebuilt world. Physical Steam Deck/Windows/Android decoding and focus/timing checks remain open. Existing snapshot shutdown resource warnings are not new video failures.
- Run from repo root with clean disposable data:
  `XDG_DATA_HOME=/tmp/title-attract-qa-data godot --headless --path . --script res://tests/title_attract_qa.gd`
- All current export presets use all_resources and exclude tests/tools/shots only, so the OGV is included. No exports executed.
