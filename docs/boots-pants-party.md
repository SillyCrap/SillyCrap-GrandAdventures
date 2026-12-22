# Boots & Pants: the first deck reel

[Owner’s club concept](https://drive.google.com/file/d/1dlUEL6Ommq4AkRGRAMUCeYtEWPFvgUnH/view) · [Existing hall](boots-pants-club.md)

Three anonymous partygoers use two color-varied copies of the village rat rig and the shared yak rig, with the original walking and gesture clips. Their repeated side-steps, turns, and gestures are limited to the marked outdoor dance area. They are scenery, not new copies of named townsfolk, and do not block the entrance, the balcony, or the main climb. No change to deck or route geometry.

The party wakes within 17 m of a locally controlled hero on the same level or balcony, and unloads when both players are out of range (22 m exit distance). It has no collision, quest, input, or network traffic, and casts no dynamic shadows. While resident, the three base meshes total 25,402 triangles before model LOD. This pass doesn't add a music cue, full crowd, or player dance control.

Native regression: `godot --headless --path . --script tests/boots_pants_party_qa.gd`.

## Original club music

The deck and both floors use an original 112 BPM groove: 32 bars (68.57 s), using just a recorded acoustic kit and electric bass. The deep kick leads, with quiet hats and descending floor-tom fills. No synthesized instruments or commercial samples. [Sources and rebuild instructions](../assets/music/BOOTS_PANTS_SOURCES.md).

The track feeds the Music bus at −15 dB before the game's Music slider. Outside the hall it gradually fades in over the approach and passes through a 105 Hz low-pass filter, so players hear the bass through the walls. Entering either floor opens the filter smoothly without restarting the loop. The balcony and outdoor dance deck stay muffled. One shared mix follows the strongest nearby local seat, never stacks louder when two arrive, ignores remote avatars, and fades/stops when everyone leaves. An online guest's own viewed character is eligible. It resumes its position on return. This is localized proximity-gating over shared machine speakers, not separate audio outputs for local split-screen players.

Headless Godot test: `godot --headless --path . --script tests/boots_pants_music_qa.gd`. It checks the imported loop and Music bus, in-range second-seat activation, single-mix volume with two local seats, fade/stop away from the club, and guest-view eligibility with fixture seats. Actual device loudness and online gameplay are not covered by this fixture.

### Building motion

The upper walls, rear trim and roof stretch on the actual 112 BPM playback
clock, with less lift in the breakdown and room to settle between kicks.
The porch, deck, lower hall, visible door frames, railings, and all physics
stay anchored. The animation uses one small visual transform for the upper
art; no collision shapes or movement code follow it. The focused
`tests/boots_pants_roof_beat_qa.gd` checks both entrances and floor support
while the upper art is at full stretch.

The two snow panels use a pin-edged vertex deformation with a kick-timed swell.
Snow rises most on the strong beats, settles between hits, and sits quieter in
the breakdown. Roof, doors, and walking collision are unchanged by the snow.

## December 21 motion repair

The building and patrons now use a shared beat clock which advances during
the silent approach, then follows the playing music. Strong kicks stretch the
upper artwork by a nominal 15.5%; fascia overlaps the static structure, and
the roof snow visibly swells. The three stage patrons use more expressive
side-steps and gestures synchronized to the same beat. The physical lower
hall, four openings, rails and walking floors remain fixed.

Live native regression (`tests/boots_pants_live_beat_qa.gd`) measured 9.54%
roof stretch before audio became audible, over 10.1% at audible proximity,
and snow swell 0.863. It verified three active imported dancer rigs, bass
outside, full mix inside, fixed bodies, and unload when away. Separate roof
and audio suites passed. Physical device/GPU review remains open.
