# Thunderhorn Bellwraith — First-pass animation readiness (not gameplay integration)

## Authentic source
The owner-supplied Meshy sculpt is the existing verified static derivative in `assets/models/dimension_capture/beasts/thunderhorn_bellwraith`. This pass adds only the rigged derivative in `rig/`. The parent geometry, UVs, normals, indices, material and original 2048 × 2048 PNG are used byte-for-byte via glTF external relative references. The static asset remains independently loadable. The checked-out source Git blob hashes matched main:
- Original GLTF: 98ac3943434133ad06421524e917f4328889feae
- Geometry 0: da4384c6442307ce26600baa0b8d6f953afb476d
- Geometry 1: ccf20170f1f6a1fa9cb52d5179fe1cd83fb69463
- Original PNG: 2beac1864f7b9a68148b9362d568f1297f4a59da

## Anatomy and skin
24 fitted controls: root, pelvis, spine, chest, neck, head, four individually positioned upper/lower/pastern/hoof chains, tail base and tip. Eight normalized influences; welded identical position rows used for neighborhood smoothing without modifying mesh or UVs. Rigid horn weighting is kept with the head. Source welded connectivity is one 82,094-position surface with two tiny disconnected 7- and 4-vertex fragments: horns, bells, ropes, saddle and external ears are fused, **not** genuine detachable pieces. They should not be falsely split or claimed to have independent articulation. Full mouth/ear/rope/bell articulation remains a future mesh repair task; this is not final combat or walk animation.

## Native QA
Godot 4.8 native import using unchanged static asset and new rig:
- Original 179,826 triangles and 235,186 source position rows (exact same static accessors and buffers).
- Eight actual native skin influences; max weight normalization error 0.000106843.
- 24 native controls, one skeleton/mesh/animation player, original 2K mipmapped texture.
- Two restrained first-pass clips: Thunderhorn — Idle Vigil; Thunderhorn — Listening Preview.
- Both sampled bind errors 0.000116403, actual native motion 0.012097m and 0.012663m.
- On each clip's native one-third-time pose, 534,463 edges longer than 0.002m tested, zero >1.6× strain; peaks 1.069454× and 1.082609×.
- 17/17 native render QA checks passed, both rendered poses visually reviewed: original horns/bells/face/ropes/saddle/tail retained.
- Compact buffers preserve exact verified byte spans; final compact derivative reimport 15/15.

## Rebuild and test
Install Python numpy and scipy for the offline authoring tool. From repository root:
```sh
python tools/character_rigs/rig_thunderhorn.py assets/models/dimension_capture/beasts/thunderhorn_bellwraith /tmp/thunderhorn-expanded
python tools/character_rigs/compact_thunderhorn.py /tmp/thunderhorn-expanded assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig
godot --headless --editor --path . --import
godot --headless --path . -s tests/thunderhorn_bellwraith_rig_qa.gd -- thunderhorn_bellwraith
```
The QA script optionally accepts `render` with native display. No gameplay encounter, attack, capture reward or release is changed by this candidate.
