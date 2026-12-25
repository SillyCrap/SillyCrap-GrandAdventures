# Tarot VI — Corrupted Carl: authentic intake candidate

Owner Drive model `Corrupted Carl_Meshy_AI_2026-12-24_36f634.obj` (archive ID 1yRKF40r4_rL7YXpcmWRFMMaXxKUdBXwB), 41,867,204 bytes, SHA256 1d9ca0962dbc4281fe34242ae9a78d82f0fc6a50ed6dfc120effd2f416792d49; original archive retained intact. Exact owner card `6 The Lover.jpeg` (ID 12llRBNVRrpuigvSn3Ztv--PLJqKQAyhD), 864×1152, SHA256 1d2827aae9a67ea074248668e512689b90762d6d715a6aa2c943a6c9849f9cb5 depicts VI • The Lovers Reversed: Corrupted Carl, clean toxic attraction aggro / honey-high unstoppable heartbroken rampage. This is the authentic quadrupedal boss counterpart, not the normal playable Carl model or his existing movements.

Original high-quality OBJ 444,748 vertices/889,660 triangles, one connected source component. Source includes real curved horns, horn rope, hanging ear bells, skull collar bell, protruding arrows, tail, open mouth and protruding tongue; no imaginary stand or detached accessories. Original master stays unchanged. UV-retained 270,000-triangle runtime derivative retains all connected features. Original 2048×2048 PNG embedded byte-identically SHA256 a019a2262ab831032f8dd1c8fd641cf550b6dfd3eb7daff999da6cb413808a70.

## Candidate

- `tarot_06_corrupted_carl_rigged.glb`, 24,423,368 bytes, SHA256 36a91ec48e23d64b1aa2947fb76fe948b1402331821f1d666ee2bfd3c2135c07. Exact candidate saved separately in owner Library. Not committed as a binary or wired into gameplay.
- 42 lower-case controls: real fore and hind limb chains with shoulder, cannon/forearm, pastern, hip, shin/hock and hoof articulations; four-segment tail and tuft; paired ears/bells, skull collar bell, upper/lower neck, head, jaw and two tongue controls, front/rear belly. Horns stay rigidly part of the head as fused by source.
- Native Blender 4.3.2 standalone `rig_character.py` checks source hash/scale, applies transforms, native ARMATURE_AUTO followed by a fail-safe weight repair, real pose-mode actions and NLA clips. Auto heat succeeded, zero fallback vertices; 134,918 pre-export weighted vertices, zero unweighted, max normalization error 2.83e-7. 30fps, BEZIER idle frames 1–60 and in-place walk 1–30, matching end/start. Front and opposite rear legs alternate diagonally; weighty subtle breathing/bob, head counterbalance, tail/tongue/ear/bell motion.
- `verify_tarot06.py`, `verify.log`, `tarot06_poses.png`: actual Blender glTF reimport 181,275 seam-split vertices, 270,000 triangles, 42 bones; independent strict 26-pose test, zero severe sampled edge strain (>2× and >1cm), maximum 99th-percentile ratio ≤1.016 idle / ≤1.156 walk; both loop endpoint displacements 0; original PNG byte-identical. UV-colored posed vertex silhouettes are diagnostic, not a full game-render video.
- `native_tarot06_qa.gd`, `godot_verify.log`: Godot 4.8 native runtime GLTFDocument import, one skeleton, 42 lower-case bones, actual idle 2s and walk 1s with pose changes. No import configuration edits.

Basic loops are only a verified rigging/framework candidate. Story, Tarot location, special combat moves, rooftop/city placement, actual boss activation, physical device and full-world testing are unimplemented here. No release and no changes to normal Carl.

Command:
```
blender --background --factory-startup --python rig_character.py -- --input "Meshy_AI_Corrupted_Carl_20261224_texture_obj/Meshy_AI_Corrupted_Carl_20261224_texture.obj" --output tarot_06_corrupted_carl_rigged.glb --triangles 270000
```
