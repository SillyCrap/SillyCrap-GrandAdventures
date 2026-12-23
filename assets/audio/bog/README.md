# Honey Bog audio — effects and original porch loop

19 prepared mono 48 kHz Ogg Vorbis clips, with six individually cut frog croaks, evening chorus, four pitched nonverbal laughs, cough/wheeze, four honey sounds, one cavern sneeze and a swamp bed. No Spyro assets are used. All 19 decoded and imported in clean Godot 4.8; no runtime wiring/placement by Dot. No listening QA is claimed (audio input wasn't available). Listen and tune in context before finalizing; the laughs originated in human nonverbal recordings and are pitch-shifted for frog characters.

Most clips measured -16 to -18 LUFS, with peak headroom at least 1.6 dB; four dynamic sounds (sneeze, pour, squelch and wheeze) are quieter to retain transient headroom. The three loops use short crossfades and are intended for AudioStreamOggVorbis.loop; enable loop when constructing each stream. Don't normalize the per-source swamp bed to overpower dialogue/music. Cave sneeze is a layered breath, low sneeze, echoes, gurgle and late drips. Use positional bus and trigger from actual cave event; do not loop.

## Source credits

- USC Optical Sound Effects Library, Craig Smith, [Red Library: Animals Misc](https://archive.org/details/Red_Library_Animals_Misc), [Red Water 1](https://archive.org/details/Red_Library_Water_1), [Red Water 2](https://archive.org/details/Red_Library_Water_2), [Red Voices Men 1](https://archive.org/details/Red_Library_Voices_Men_1), [Red Voices Men 2](https://archive.org/details/Red_Library_Voices_Men_2), [SSE Animals](https://archive.org/details/SSE_Library_ANIMALS). Each archive item explicitly identifies CC0. Lossless source FLACs downloaded and verified against archive MD5.
- Cave sneeze source: [Sneeze.wav, transitking](https://freesound.org/people/transitking/sounds/59324/), CC0; public high-quality playback preview, not original WAV (account download). Heavily transformed and mixed with verified USC lossless originals.
- Honey squelch: [Squelching Noises, septalium1](https://freesound.org/people/septalium1/sounds/583831/), CC0; public HQ playback preview, not original MP3. Upgrade both preview-derived sources from originals if desired.
- All source license [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No game soundtrack or trademarked sound files used.

See [manifest](SOURCE_MANIFEST.json) for source links and per-clip selection/processing. The 19-clip effects pass is separate from the original 4-bar porch loop below.

## Bog Porch Reverie — acoustic banjo loop

`bog_banjo_loop.ogg` is a new original four-bar G-major pentatonic phrase at 72 BPM, played from recorded individual notes of an SX 6-string guitar banjo. Source: itsclipping, [Ganjo](https://github.com/sfzinstruments/ganjo), [CC0-1.0 license](https://github.com/sfzinstruments/ganjo/blob/main/LICENSE.md), [v1.000 sample ZIP](https://github.com/sfzinstruments/ganjo/releases/download/v1.000/ganjo-v1.000.zip). No source composition or commercial game audio; this is not an actual yueqin recording. Round-robin recordings were retuned and rearranged, with warm early reflections and look-ahead limiting. Source ZIP and individual WAV checksums, exact original score and operations: [BANJO_SCORE.json](BANJO_SCORE.json).

Technical QA: 13.333333 s (exact 640,000 samples), 48 kHz mono Ogg Vorbis, −16.7 LUFS I, −1.3 dBTP, normalized seam jump 4.19e-7. Clean Godot 4.8 import and native AudioStreamOggVorbis playback instantiation passed. **Opt in to looping** (`stream.loop = true`, `stream.loop_offset = 0.0`); default loop is false. Position in the swamp/porch with distance attenuation, tune alongside existing sounds. In-context listening QA and runtime integration remain with Claude.
