# Tarot #4 — Tyrant Sergeant Cheeks (The Emperor) — authoring candidate

Owner-provided source, not a replacement for ordinary Cheeks. Drive ID 1NXlPwvo_3jl-7diSR6zVMUaibu_uPdG8; exact archive Tyrant_Sergeant_Cheeks_Meshy_AI_2026-12-24_559cbd.obj.zip, SHA256 857fa40450462bab3a46e24deb559e3815f7036cb4bb3b0af7d41cc809643e54. Original OBJ SHA256 bfda3e258b5fc5713a88c50661de3862ec407377fe95ca8a5133277ae51027b0. Original 2048×2048 PNG SHA256 26b75251aca5e2fde6eb182ea6f8511e35db254fcfc1f0d46fa20164d5fe20e9. Exact original PNG bytes embedded in all four outputs; source archive, original OBJ/MTL/PNG unchanged.

## Anatomy and separate props

Original 856,337 vertices and 1,714,986 triangles. Orthographic source inspection and sole-only projections established four actual disconnected components: body 771,316 vertices/1,544,956 triangles, spiked megaphone 39,031/78,058, dagger 23,276/46,548, and display plaque 22,714/45,424. Props are exported independently at original source positions with all original triangles; **not auto-attached to character**. Plaque reference only. No substitute model or recreated prop. Body UV-preserving derivative has 360,000 triangles, 178,838 Blender vertices, 261,389 seam-expanded native vertices. Original high-detail source remains untouched. Actual sole grounded at origin; +Z-forward Y-up OBJ maps to -Y-forward Z-up Blender, Y-up glTF exported for Godot.

71 anatomically fitted lower-case controls: root, pelvis, spine, chest, neck, head, upper beak and lower jaw, clavicle/upper-wing/fore-wing/wrist with five two-segment primary feather chains per side, thigh/shin/hock/foot and four independent toe/claw chains per side including rear hallux, jacket flap and hem, seven tail/fan controls. Beret and glasses follow the head; no invented fingers. ARMATURE_AUTO succeeded with zero unweighted vertices, edge smoothing and normalized up-to-eight influences; nearest fitted segment fallback retained for reproducibility.

## Reproduction

Extract exact source archive. Use single standalone bpy authoring script:

```sh
blender --background --factory-startup --python rig_character.py -- --input /path/to/Meshy_AI_Tyrant_Sergeant_Cheeks_20261224_texture.obj --output /path/to/project/assets/characters/tarot_04_tyrant_sergeant_cheeks_rigged.glb
```

Optional --triangles 0 preserves full body topology; checked output uses default 360k. Blender 4.3.2 applies transforms before automatic parenting, computes proportional measured bone placement, authors 30fps BEZIER idle 1–60 and walk 1–30 with exact equal endpoints, unmuted idle/walk NLA tracks and Y-up skin/animation export. No direct binary/keyframe editing or import bookkeeping changes.

## Final verification

- Native Blender reimport: 71 bones, 178,838 weighted authoring vertices, maximum pre-export normalization error 3.2e-7; original 2K albedo byte-identical for body and all props. 34 sampled poses had zero severe edges simultaneously >2× and >1cm change. Worst ratio 2.52 on shorter geometry; geometric test, not all possible poses. Both loop endpoint meshes identical (0 displacement), root in place.
- First pass every-frame sole analysis found 22.4mm ground penetration. Refined authoring script now evaluates actual toe surface per frame and corrects pelvis height only. All 90 frames pass: planted walk sole 0.49995–0.50029mm above ground, opposite foot rises up to 40.45mm; idle max planted gap 3.92mm. No root translation.
- Godot 4.8 native GLTFDocument 269/269: true 2.0s idle / 1.0s walk, 71 actual joints, actual changing wing, head and toe poses, exact rotational endpoints/root in place, 261,389 native vertices/360k triangles and zero unweighted skin vertices (eight influences, max error 0.000107). All three independent props exact full triangle counts and no skin/animation.
- Actual native rendered idle and walk previews are included for visual inspection; no generated substitute. No full game encounter, attack set, grip, physical hardware or gameplay validation. Keep ordinary Cheeks untouched. No boss activation until owner-approved combat/placement and native assembled-game checks.

Run verifiers in this standalone folder (original source PNG via --texture or extracted source/ path):
```sh
blender --background --factory-startup --python-exit-code 1 --python verify_cheeks.py -- --texture /path/to/original.png
blender --background --factory-startup --python-exit-code 1 --python foot_contact.py
godot --headless --path . --script native_tarot04_qa.gd
```

## Checked asset handoff

Private project authoring package: tarot_04_tyrant_sergeant_cheeks_authoring_verified.zip; 44,898,224 bytes; SHA256 ed3fbfc4212815b27bacf233600575e16d119431e1209f651ce64fd08bd2e64c. Core GLB hashes and native results unchanged from version 0; optional explicit texture argument independently verified in a folder with no extracted source. The four GLBs and native screenshots/metrics are saved in the user's Library and ready for authorized binary transport. Repository authoring source/test files under tools/asset_authoring/tarot04 are ignored by normal Godot imports. This doc does not imply the binary or live boss is on main. Ordinary Cheeks source/runtime untouched.
