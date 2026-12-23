# Honey Bog audio — first pass

19 prepared mono 48 kHz Ogg Vorbis clips, with six individually cut frog croaks, evening chorus, four pitched nonverbal laughs, cough/wheeze, four honey sounds, one cavern sneeze and a swamp bed. No Spyro assets are used. All 19 decoded and imported in clean Godot 4.8; no runtime wiring/placement by Dot. No listening QA is claimed (audio input wasn't available). Listen and tune in context before finalizing; the laughs originated in human nonverbal recordings and are pitch-shifted for frog characters.

Most clips measured -16 to -18 LUFS, with peak headroom at least 1.6 dB; four dynamic sounds (sneeze, pour, squelch and wheeze) are quieter to retain transient headroom. The three loops use short crossfades and are intended for AudioStreamOggVorbis.loop; enable loop when constructing each stream. Don't normalize the per-source swamp bed to overpower dialogue/music. Cave sneeze is a layered breath, low sneeze, echoes, gurgle and late drips. Use positional bus and trigger from actual cave event; do not loop.

## Source credits

- USC Optical Sound Effects Library, Craig Smith, [Red Library: Animals Misc](https://archive.org/details/Red_Library_Animals_Misc), [Red Water 1](https://archive.org/details/Red_Library_Water_1), [Red Water 2](https://archive.org/details/Red_Library_Water_2), [Red Voices Men 1](https://archive.org/details/Red_Library_Voices_Men_1), [Red Voices Men 2](https://archive.org/details/Red_Library_Voices_Men_2), [SSE Animals](https://archive.org/details/SSE_Library_ANIMALS). Each archive item explicitly identifies CC0. Lossless source FLACs downloaded and verified against archive MD5.
- Cave sneeze source: [Sneeze.wav, transitking](https://freesound.org/people/transitking/sounds/59324/), CC0; public high-quality playback preview, not original WAV (account download). Heavily transformed and mixed with verified USC lossless originals.
- Honey squelch: [Squelching Noises, septalium1](https://freesound.org/people/septalium1/sounds/583831/), CC0; public HQ playback preview, not original MP3. Upgrade both preview-derived sources from originals if desired.
- All source license [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No game soundtrack or trademarked sound files used.

See [manifest](SOURCE_MANIFEST.json) for source links and per-clip selection/processing. No moon lute or music delivered in this pass.
