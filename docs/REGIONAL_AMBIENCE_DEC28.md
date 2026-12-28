# Quiet regional environmental audio — Dec 28
Owner: more HD environmental sounds specific to each place. Low volume, just present.
First coherent batch, source candidate at main c05a2e127dd9d028760b566b65b94d0d6730b322.

## Sound design / source rights
Five 32-second original seamless nonmusical soundscapes, one distinct 2.6–3.0s detail each.
- Stiffles/Larry hut and snowy wood: light filtered authentic wind, needle/branch rustle and soft stick movement. Inside the hut, -9dB additional shelter.
- Honey Bog: low authentic birds/insect stock with scattered honey bubble plops; no blizzard.
- Bee Cave: damp irregular drips and physically inspired diffuse reflection tail.
- Cloud Dock: low wind, irregular timber/rope friction, spatial creaking.
- Lantern Town: muted distant nonverbal animal activity and snow footsteps, no intelligible speech.

No external downloads or music. Composed from the original authorized project recordings,
exact source Git blob IDs pinned in `tools/audio/compose_regional_ambience.py`.
Source credits remain in `assets/sfx/CREDITS.md`: wind SketchMan3, birds isaiah658,
queenbee Insect Sounds, rat qubodup, chick Baby Animals pack, footsteps IgnasD.
Existing authored drip/plop are original project game effects. All audio reused only
from the owner's existing project; no claim that lower-rate original segments are native HD.
Original procedural friction/turbulence/reflection layers generated at 48kHz;
the mix masters are 48kHz mono PCM24, 10 exact masters retained outside runtime staging.
Runtime 48kHz mono Vorbis Q5 clips, approximately 1.7MB total, actual decoded RMS
beds -22.93 to -22.39 dBFS; details -26.03 to -25.27, decoded peak <= -5.66 dBFS.
Nominal close-bed mix -37.93 to -37.39 dBFS including existing Ambience bus -2;
detail -40.03 to -39.27 dBFS, plus physical falloff and user volume. Multiple
local seats share their speakers, so overlapping sources can add naturally.
All encoded loop seam sample transitions are below ordinary adjacent-sample p95,
no hard digital reset. Audition deliberately louder than runtime before user volume.
Master generation deterministic; original inputs/credits are preserved.

## Runtime contract
New director is attached by a single Main hook. Existing Sfx/weather/voice/music
code is unchanged. Own audio on existing Ambience bus. At most five 3D audio sources
(one deduplicated anchor per local seat, each with bed and detail), one poll at 4 Hz,
short gain transitions, 44m max range and 13m distance unit, no audio from remote
LAN seats, dormant companions, Bubble World, menus, title or actual cinematic
camera/actor leases. No new physics, geometry, HUD, audio filters, global loop,
background resource preload or replicated audio events. A source's first detail
waits 16–42s, then 25–55s; quiet randomized pitch. Loaded at actual local acoustic
interest and stopped/freed on departure. Spatial locations are conservative
authored source bounds and existing BeeCavePassage shape; no claim whole-map
coverage or final speaker mix on actual hardware.

## Native proof
Godot 4.8 isolated native source fixture using exact voice gate and cave passage,
actual imported OGG playback players and bus. 28/28, clean verbose exit:
all ten original resources, five region anchors, lower/upper cave/dock separation,
two simultaneous local seats, remote ignored, guest local seats, actual player
loop/sparse detail start, quiet gain and unchanged user bus, hut damping,
dedup/unload, title/menu/cinematic and dormant/Bubble World exclusions;
actual active world teardown releases director, both owned audio players and both native streams.
The first rapidly advanced fixture quit before the asynchronous audio mixer had
consumed its stop instructions: verbose trace contained only Vorbis playback/packet
references, no leaked Nodes. Revised fixture explicitly frees an active world, checks
weak references, and allows 1s real mixer drain before quitting, with zero warnings
or errors. No production wait, no ownership change, and no suppression.
Fixture run:
`godot --headless --path . --script tests/regional_ambience_native_qa.gd`.
No rendered full game, speaker audition, Android, or frame-rate hardware claim.
