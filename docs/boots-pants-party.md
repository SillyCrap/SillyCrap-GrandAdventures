# Boots & Pants: Spires gorge deck reel

[Owner’s club concept](https://drive.google.com/file/d/1dlUEL6Ommq4AkRGRAMUCeYtEWPFvgUnH/view) · [Relocated hall](boots-pants-club.md)

Twenty anonymous partygoers use eight varied imported rigs (rat, yak, ram, frantic cat, young rat, honey cat, Gomez and Walter) across the lower dance hall, the outdoor gorge deck, upper gallery and sky lounge. Shared original walking/action clips drive side-steps and gestures to the actual club beat. These are scenery, not copies of named townsfolk, and have no collision or quest/network traffic. They unload outside the wider hall proximity region and cast no dynamic shadows.

All 20 imported rigs loaded in a native scoped test; `tests/boots_pants_party_qa.gd` checks actual Main placement and lifecycle. Full bespoke dance moves and physical-device performance remain open.

## Original club music

The deck and three floors use an original 112 BPM groove: 32 bars (68.57 s), using just a recorded acoustic kit and electric bass. The deep kick leads, with quiet hats and descending floor-tom fills. No synthesized instruments or commercial samples. [Sources and rebuild instructions](../assets/music/BOOTS_PANTS_SOURCES.md).

The track feeds the Music bus at −15 dB before the game's Music slider. Outside the hall it gradually fades in over the approach and passes through a 105 Hz low-pass filter, so players hear the bass through the walls. Entering the indoor lower/upper hall or sky lounge opens the filter smoothly without restarting the loop. The balcony and outdoor dance deck stay muffled. One shared mix follows the strongest nearby local seat, never stacks louder when two arrive, ignores remote avatars, and fades/stops when everyone leaves. An online guest's own viewed character is eligible. It resumes its position on return. This is localized proximity-gating over shared machine speakers, not separate audio outputs for local split-screen players.

Headless Godot test: `godot --headless --path . --script tests/boots_pants_music_qa.gd`. It checks the imported loop and Music bus, in-range second-seat activation, single-mix volume with two local seats, fade/stop away from the club, and guest-view eligibility with fixture seats. Actual device loudness and online gameplay are not covered by this fixture.

### Building motion

The uppermost central decorative gable and roof stretch on the actual 112 BPM playback
clock, with less lift in the breakdown and room to settle between kicks.
The porch, deck, all walkable floors, visible door frames, railings, and all physics
stay anchored. The animation uses one small visual transform for the upper
art; no collision shapes or movement code follow it. The focused
`tests/boots_pants_roof_beat_qa.gd` checks both entrances and floor support
while the upper art is at full stretch.

The two snow panels use a pin-edged vertex deformation with a kick-timed swell.
Snow rises most on the strong beats, settles between hits, and sits quieter in
the breakdown. Roof, doors, and walking collision are unchanged by the snow.

## Spires relocation motion regression

The shared beat clock advances during the silent approach, then follows playing music. Native scoped live-beat regression (`tests/boots_pants_live_beat_qa.gd`) measured 10.084% stretch before audio became audible, 10.14% at audible proximity, and snow swell 0.863. It verified 20 imported dancer rigs, bass outside, full mix inside, and fixed physical bodies. Separate roof and audio suites passed. Physical device/GPU review remains open.
