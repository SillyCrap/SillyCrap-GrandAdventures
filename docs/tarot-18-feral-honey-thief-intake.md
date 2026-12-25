# Tarot XVIII — Feral Honey-Thief Cats: authentic intake candidate

Owner Drive model: Feral Honey-Thief_Meshy_AI_2026-12-25_491bfd.obj (archive ID 1Fn6quvn_CvYWkgEf_mqciJBoKe-Lk8Oo), 49,966,362 bytes SHA256 05662886ed9e996c7148cc855641e8ef0c6d9fe0da3a77db08b31601937c82d5. Original master archive retained intact. Exact card: `18 Feral Honey Thief Cats.jpeg` (ID 1uhBvBm3gpGqwotNJSyyOoDKkH38-aNR_), 1728×2304, SHA256 cef740023066766338eadda1da1fb4022c745530cf1cdc7651e9e8a3a89cef60. Card text says clean toxic honey heist / honey-high chaotic rooftop ambush. This is one authentic orange-tabby member, not all three pictured cats; no encounter behavior implied. Normal Thief Cat stays separate.

Source OBJ 559,548 vertices/1,119,696 triangles. Measured body-only connected component 548,613 vertices/1,097,830 triangles; exact disconnected display plinth 10,935 vertices, separated from character geometry by 4.059 mm. The source stays untouched; native Blender derivative excludes only that separate display component, then uses UV-preserving decimation to 280,000 triangles (source full high quality remains retained). Actual original 2048×2048 PNG embedded byte-identically SHA256 4c83fc98ca5c75998587c0026b1a8952c4fb18860114579a3ba7055852201a56.

## Candidate
- `tarot_18_feral_honey_thief_rigged.glb` SHA256 67d8f0ffb3cffe1d6e09e5f3462f725e927a09a30361c919d42956952be375ba.
- 45 lower-case fitted controls, including six tail segments, biped digitigrade ankles/hocks/toes, both ears, jaw, claw groups, forearms, hand and garment/wrap controls. Auto weighting completed; 139,698 pre-export weighted vertices, zero unweighted; maximum normalization error 2.31e-7.
- Native Blender script `rig_character.py`. Standalone deterministic source hash/bounds checking; native auto weights plus normalized geometric fallback; no glTF/FBX/scene keyframe/skin editing. Bezier 30 fps idle 1–60 and walk 1–30, matching end/start, root stays in place, both exact named NLA tracks unmuted.
- `verify_tarot18.py`, `verify.log`, `tarot18_poses.png` (UV-colored actual evaluated vertex projections, not a graphical runtime render). 26 sampled poses, no edge exceeded 2× stretch and >1cm displacement; max 99th percentile idle 1.088, walk 1.156. Both endpoint displacements exactly 0. Source PNG hash exact. Blender glTF reimport 201,826 seam-split vertices, 280,000 triangles, 45 bones.
- `native_tarot18_qa.gd`, `godot_verify.log`: Godot 4.8 native runtime GLTFDocument import, one skeleton, 45 lowercase bones, exact idle 2s/walk 1s with evaluated head pose changes. No .import edits. 
- Basic loops are a rigging framework, not a complete animated battle. Actual cat squad composition, rooftop spawn route, attacks, camera and full-world testing are not wired or claimed. Candidate not yet on main. No new release.

Command:
```
blender --background --factory-startup --python rig_character.py -- --input "Meshy_AI_Feral_Honey_Thief_20261225_texture_obj/Meshy_AI_Feral_Honey_Thief_20261225_texture.obj" --output tarot_18_feral_honey_thief_rigged.glb --triangles 280000
```
