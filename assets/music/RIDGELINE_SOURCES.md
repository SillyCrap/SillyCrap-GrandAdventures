# Beyond the Ridgeline (title theme)

Original composition and arrangement for *The Grand Adventures of Stiffles and Larry*, 160 BPM in D minor. The lead and layered rhythm parts are played from recordings of an electric guitar; the bass and drum kit are also recorded instruments. No reference soundtrack audio is used.

| Part | Source | Terms |
|---|---|---|
| Lead, clean accents, layered rhythm guitar | [FSBS Electric Guitar Clean #1, small bridge-pickup bank](https://freepats.zenvoid.org/ElectricGuitar/clean-electric-guitar.html), version 2026-08-07. Fender electric guitar sampled by the FreePats contributors. The lead and rhythm receive additional drive and cabinet filtering in this arrangement. | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| Bass | [Picked Bass Guitar YR](https://freepats.zenvoid.org/ElectricGuitar/clean-electric-bass.html), version 2019-09-30. Yamaha RBX recorded by Andrea Biasior. | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| Acoustic kit | [MuldjordKit](https://freepats.zenvoid.org/Percussion/acoustic-drum-kit.html), recorded by Lars Muldjord in 2010, stereo SF2 version assembled by Roberto for FreePats (2020-10-18). Samples are sequenced, mixed, and mastered into this track. | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

Only the rendered Ogg ships, not the source sample libraries. To rebuild locally, download each listed SF2 archive and unpack the banks to `guitar.sf2`, `bass.sf2`, and `drums.sf2` in one directory. With NumPy, SciPy, the FluidSynth library and FFmpeg installed:

```sh
python3 tools/title/render_hilltop_theme.py /tmp/ridgeline.wav /path/to/banks
ffmpeg -i /tmp/ridgeline.wav -c:a libvorbis -q:a 5 assets/music/beyond_the_ridgeline.ogg
```

The 12-bar loop is 18 seconds. Do not trim or apply end fades to the in-game track; ambience is wrapped into the start for gapless looping.
