# Cinematic overhaul

Source candidate. Not a release.

## What the player sees

The old opening film is a 1280×720 illustrated video, 9.0 MB and 27.5 seconds. It still plays while the mountain loads. After that film ends or is skipped, the owner's ~15s trailer plays fullscreen from `assets/video/opening.ogv`, or from `assets/video/opening_720.ogv` on Android and on low or medium quality. The title menu follows the trailer. Any button skips either film. The trailer has no narration, so no cue sheet is shipped. Music credit: [opening trailer sources](../assets/music/OPENING_TRAILER_SOURCES.md).

The loading film still holds the trailer until the film finishes, even when the title shell is already ready. On a fast machine that wait is most of the 27.5 seconds, which delays a 15-second trailer. A later change could fade the loading film as soon as the title shell reports ready, then start the trailer, without removing the loading film. Skipping the loading film already reaches the trailer immediately.

The title already had a 60-second idle reel made from a 720p video. Idle attract now starts after 25 seconds and plays live in-engine clips: the six-gold dolphin fare and Mayor Chuanshan's unpaid-fare gag, Jui Jui fruit reactions, Larry bouncing on Stiffles' head, the climb, the blizzard, and the campfire. Any input returns to the menu.

## Narrator

Cutscenes use the existing narrator bank in `assets/narrator` and the lines in `scripts/narrator_lines.gd` whenever a recording already exists. New lines live in `scripts/story/cinematic_lines.gd`. If a recording is missing, the subtitle still shows and the narrator stays silent rather than borrowing another voice.

The new lines were added to `scripts/narrator_lines.gd` and recorded with the existing Kokoro narrator pipeline (`python3 tools/voices/record.py`), using the same `am_fenrir` voice settings as the rest of the bank. If a later line is added and not yet recorded, the subtitle still shows and the narrator stays silent.

## Authoring a new cutscene

1. Add the subtitle to `scripts/story/cinematic_lines.gd`.
2. Add a shot dictionary to the intro timeline, or a clip name to `AttractReel.CLIPS`.
3. Point the shot at a narrator beat id. Existing ids such as `start`, `map1`, `storm1`, and `fire1` already have voice.
4. Keep gameplay authority untouched. Story beats only present; they do not grant map pieces, fares, or quest progress.

## Gameplay left alone

The dolphin fare, Mayor Chuanshan denial, Jui Jui powers, and Larry's repeated head bounce are shown only in attract clips. Normal play is unchanged.

## Quality

Desktop defaults prefer native resolution, MSAA, high texture detail, and 16× filtering. Android defaults to the medium preset. The high preset is available when the device can hold it.

## Checks

```
godot --headless --path . --script tests/cinematic_overhaul_qa.gd
CINEMATIC_CAPTURE_DIR=/tmp/cinematic_capture godot --path . --rendering-method gl_compatibility --script tools/cinematic_capture.gd
```
