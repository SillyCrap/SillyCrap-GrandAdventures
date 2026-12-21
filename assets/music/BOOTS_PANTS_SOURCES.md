# Boots & Pants Club: recorded instruments

Original arrangement. The game ships a mixed Ogg loop only. No synth sounds,
commercial audio, or instrument banks ship in the game.

| Instrument recording | Source and credits | License |
|---|---|---|
| Acoustic kit | [MuldjordKit, FreePats](https://freepats.zenvoid.org/Percussion/acoustic-drum-kit.html), recorded by Lars Muldjord (2010); stereo SF2 assembled by Roberto for FreePats (2020-10-18). The recordings were sequenced, equalized, and mixed. | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Yamaha RBX electric bass | [PickedBassYR, FreePats](https://freepats.zenvoid.org/ElectricGuitar/clean-electric-bass.html), recorded by Andrea Biasior (2019). The recordings were sequenced, equalized, and mixed. | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |

Extract the two SF2 releases into a local folder named however you like,
renaming the kit `drums.sf2` and the picked bass `bass.sf2`. Run
`python3 tools/bake_boots_pants_beat.py /path/to/folder` with NumPy, SciPy,
the FluidSynth sample playback library, and FFmpeg. Only the baked mix goes into the game.
