# Sound credits

Most legacy effects are CC0 from OpenGameArt.org; other sources and licenses are credited below. Recordings are trimmed, split and level matched for the game.

| Files | Source | Author |
|---|---|---|
| snow_step_* | Walking on snow sound | IgnasD |
| wind_loop | Wind whoosh loop | SketchMan3 |
| storm_loop | Storm Arwen 2022 | Tsorthan |
| fire_loop | Fire crackling | AntumDeluge |
| boom, sub_boom | Muffled distant explosion | NenadSimic |
| whoosh | Air whoosh | pyranostudios |
| birds_loop | Ambient bird sounds | isaiah658 |
| ice_shatter | Glass break | Till |
| pop_* | 3 pop sounds | wubitog |
| shotgun_rack | Shotgun reload sound effects | zer0_sol |
| shotgun_blast | Gunshot sounds | Tabasco |
| bell_* | Bell dings / chimes | PWL |
| squish_* | Squish sounds effects | EZduzziteh |
| punch_* | 37 hits / punches | Independent.nu |
| thud_* | 12 wet towel hitting / falling sounds | qubodup |


## Character voices and effects (assets/sfx/voices), all CC0 from OpenGameArt
- Baby Animals Sounds Pack (moo, whinny, peeps, baa, bleat): https://opengameart.org/content/baby-animals-sounds-pack
- Sci-Fi Aliens and Cows Pack (moo), qubodup: https://opengameart.org/content/sci-fi-aliens-and-cows-pack
- Yak Imitation (Belton), AntumDeluge: https://opengameart.org/content/yak-imitation
- 80 CC0 creature SFX (grunts, burps): https://opengameart.org/content/80-cc0-creature-sfx
- Camel Groan (Alf), AntumDeluge: https://opengameart.org/content/camel-groan
- Dog sounds (Gomez): https://opengameart.org/content/dog-sounds
- Penguin sounds (Walter): https://opengameart.org/content/penguin-sounds
- Sheep Baa (Granny Ram): https://opengameart.org/content/sheep-baa
- Squeaky Rat, qubodup: https://opengameart.org/content/squeaky-rat
- Frog Croaks and Ribbit Frog Sounds (Ralph): https://opengameart.org/content/frog-croaks , https://opengameart.org/content/ribbit-frog-sounds
- Bear Growls, AntumDeluge: https://opengameart.org/content/bear-growls
- Insect Sounds (Queen Bee): https://opengameart.org/content/insect-sounds
- Steam release sounds (Medusa's hiss): https://opengameart.org/content/steam-release-sounds
- Guitar (Alf's guitar): https://opengameart.org/content/guitar-0
- Bell dings/chimes (the wind chime): https://opengameart.org/content/bell-dingschimes
- Liquid Bottle Drink Set (Casey's swigs), qubodup: https://opengameart.org/content/liquid-bottle-drink-set
- Goat Bah (Stiffles' voice), BlastwaveFx.com, CC BY 3.0: https://soundbible.com/619-Goat-Bah.html
- Billy Goat Bleat (Stiffles' voice), Mike Koenig, CC BY 3.0: https://soundbible.com/852-Billy-Goat-Bleat.html

## Genuine cat dialogue calls

- `voices/cat_1.wav`, `voices/cat_2.wav`: Heismark, [Meow of a pleading cat](https://commons.wikimedia.org/wiki/File:Meow_of_a_pleading_cat.oga), original work dated 8 October 2010. Released by its creator into the public domain worldwide (unconditional reuse grant where public-domain release is not possible).
- [Original source recording](https://upload.wikimedia.org/wikipedia/commons/6/6b/Meow_of_a_pleading_cat.oga), retained without alteration at `tools/audio_sources/meow_pleading_cat_heismark.oga`. SHA-256 `fdbfa1c5d5f7f18b5713bd58d50387a008133ca5e84606757898228b3521a2ff`.
- Derived calls: trim source at 0.25s (1.30s duration) and 3.67s (1.18s duration), 70Hz high-pass, very short boundary fades, mono PCM 16-bit at 32kHz (original is narrowband 8kHz). No synthetic dialogue or pitch-altered rat samples.
- `cat_1.wav` SHA-256 `37f024c3c16f1dde70b19323bbdde918d783f3677962d52f856b9db478d72c59`; `cat_2.wav` SHA-256 `47a278a74c0595fbe723e8799d16399c233d3357dc90ea5d34758be052c815f8`.
- Known unsuitable legacy dialogue mappings: dog sound for badger, sheep bleat for yak/goat/anonymous llama, camel groan for alpaca Alf, and yak imitation for bull Belton. Goat uses the existing recorded goat call; Belton uses cattle calls with his existing deeper pitch. Badger, yak, ordinary llama and Alf use translated text/emotion marks without mismatched calls until genuine recordings are available. Their non-dialogue special action sounds are not replaced. Player Larry and Stiffles retain established nonverbal signature assets; Larry asset provenance should be reviewed separately.

## Species sound retrofit (Dec 26)
Genuine animal recordings only. See [species voice credits](../../docs/species-voice-credits.md) for per-source author, license and derived filenames. Original available source bytes, exact SHA-256 and production trim parameters are retained under tools/audio_sources/species_calls/ (not runtime imported). Freesound public HQ previews are identified as compressed source copies, not lossless masters; no upsampling or fabricated HD. Individual British Library badger derivatives are CC BY-SA 4.0; this asset license does not relicense unrelated game code.
