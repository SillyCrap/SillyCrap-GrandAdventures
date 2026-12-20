# Boots & Pants: the first deck reel

[Owner’s club concept](https://drive.google.com/file/d/1dlUEL6Ommq4AkRGRAMUCeYtEWPFvgUnH/view) · [Existing hall](boots-pants-club.md)

Three anonymous partygoers use two color-varied copies of the village rat rig and the shared yak rig, with the original walking and gesture clips. Their repeated side-steps, turns, and gestures are limited to the marked outdoor dance area. They are scenery, not new copies of named townsfolk, and do not block the entrance, the balcony, or the main climb. No change to deck or route geometry.

The party wakes within 17 m of a locally controlled hero on the same level or balcony, and unloads when both players are out of range (22 m exit distance). It has no collision, quest, input, or network traffic, and casts no dynamic shadows. While resident, the three base meshes total 25,402 triangles before model LOD. This pass doesn't add a music cue, full crowd, or player dance control.

Native regression: `godot --headless --path . --script tests/boots_pants_party_qa.gd`.
