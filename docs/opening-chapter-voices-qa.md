# Recorded opening chapter voices — owner-selected clean take

Owner requested Claude's actual existing Kokoro-82M recorder and a female daughter voice. First 12-clip pass used original narrator processing and af_heart, rejected as robotic. Four clean options presented; owner selected second, Bella. Final config **am_fenrir** speed .94 and **af_bella** speed .99, pitch/tempo 1 and effectively dry echo, using exact existing recorder model/cache, pronunciation table, loudness and Vorbis encoding. Final daughter and father intro match the selected clean audition decoded PCM hashes. Original ambient voice config and assets are unchanged. No music.

All 12 actual 44.1k mono Ogg clips (4 father, 8 daughter), duration 1.127–6.0s and decoded peaks −2.0 to −1.4 dBFS. Single source scripts/story/opening_voice_lines.gd; separate bank/stamp and record_opening.py --check 12 lines/0 missing. Actual in-game dialogue lane uses the existing Voice bus, extends captions and shot duration to audio +250ms, unreadable missing-clip fallback corrected, respects narrator setting. Exclusive real narrator queue/ambient voice lease avoids overlap, restored when scene ends/skips/aborts or node frees. No other character voice or lip-sync claim.

Native Godot 4.8 final clips: full actual Narrator and opening lane with inactive geography/host fixtures **22/22**, caption **367/367**, director **49/49**, actual source Jade **12/12**, actual source cave **13/13**, native cross natural **54/54** and skipped **68/68**. Actual P1 assigned B/G/P1 touch action only, real cave travel not bypassed, genuine shadow departure survives skip. Previous source-scope limits remain, including test-only Mayor and certificate, no physical-device or full assembled-world audio mix claim. No release. [Exact logs](asset-audits/opening-voice-native-qa.txt).

Reproduce basic real native audio-lane scope:
```sh
python3 tools/qa/make_opening_voice_scope.py --out /tmp/opening-voice-review
godot --headless --editor --import --path /tmp/opening-voice-review --quit
godot --headless --path /tmp/opening-voice-review voice_qa.tscn
````

See [recording workflow](../tools/voices/README.md) and [new shared character identity](narrator-shared-forms.md).
