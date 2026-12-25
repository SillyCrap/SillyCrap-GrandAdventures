# Tarot #5 — Larry the Llama (authentic corrupted boss) 

**Status:** Rig/idle/walk candidate verified natively. **Not** the ordinary playable Larry and not registered for live Tarot encounters yet.

## Identity and source master
- Owner-provided card: `5 Larry The Lama.jpeg` (Drive ID `14PNJuoIs4shZ3cECQ1a5qLJA9tN3Wlrj`).
- Authentic Drive archive: `Larry_the_Llama_Meshy_AI_2026-12-24_60332d.obj.zip` (Drive ID `1Xa3Sq8PLZZpBKSyCfqevfygQ-Angc0iB`, 132,887,984 bytes, SHA-256 `ffac81089e99cdaa3b5261ad64487c171c15733aece7169514e7879177f39482`). Source is the ornate crowned, red-eyed, honey-pack-laden four-legged cursed llama sculpt.
- Original OBJ has 1,545,962 vertices and 3,093,532 triangles (335,522,858 bytes), SHA-256 `cf54b11a8460785d224109b8ca8d0c36471c3d1e8e4d2e7164ea2fbcb1b1f438`. Original MTL and its 6,610,920-byte PNG remain untouched.
- Original PNG SHA-256 `2cc293c3504f9a3f3fafe27ae7d0b63e4fce7c3e65ae049bd55c3f83c94e32d4`. Final GLB embeds exactly these original bytes (not a re-encode).
- Source axis is +Z forward, Y up, explicitly converted to Blender -Y forward, Z up. Measured Blender dimensions: 0.832889 × 1.342976 × 1.903416 m. Left/right leg fit differs intentionally to respect the source's asymmetrical foreleg stance.

## Rebuild
Blender 4.3.2; deterministic standalone `rig_character.py`. No hand-written glTF/skin/keyframe edits and no Godot import-cache edits. Default preserves full source geometry. Verified game-ready derivative uses 500,000 UV-retained triangles for the actual test; source is always retained. No fidelity was removed for a Git transport limit.

```bash
# Unzip the exact master first. Use the original OBJ path and sibling original MTL/PNG.
blender --background --factory-startup --python rig_character.py -- \
  --input /path/to/Meshy_AI_Larry_the_Llama_20261224_texture.obj \
  --output /path/to/project/assets/characters/tarot_05_larry_the_llama_rigged.glb \
  --triangles 500000

# Optional full-detail authoring output, not yet run or validated on this machine:
# omit --triangles, or pass --triangles 0, using a distinct output path.
```

37 anatomical joints: root, pelvis/spine/chest, two-part neck, head/muzzle/jaw, separately fitted front and hind upper leg, knee, ankle/fetlock and hoof on both sides; two-part ears, tassels, pack and cape controls, two tail bones. Automatic heat weights succeeded for every vertex; the deterministic segment proximity fallback exists if needed, alongside anatomically gated leg weights and smoothing. Maximum normalized authoring-weight error 3.07e-7. Ordinary Larry assets were never touched.

`idle` 1–60 and `walk` 1–30, 30 FPS, exact identical first/last keyframes, BEZIER interpolation. Both NLA tracks named exactly and unmuted. Walk uses diagonal alternating feet, anatomical IK toe targets, separate knees and fetlocks, ground-following stance, lifted swing, hip/neck/tail/cape counter motion, and no forward root movement. glTF has no standardized loop-mode property: runtime animation users should set Godot's `Animation.LOOP_LINEAR` on these clips when they choose to integrate.

## Final verified binary
- Library filename: `tarot_05_larry_the_llama_rigged.glb`, 40,098,512 bytes; SHA-256 `c04289b02573f9a67df9ada80133e5a4d8123cd91e8c58d69a2c041e110b9376`. Library item `libfile_fde3_f-95817f8f2a108191afc3b3426faa2fe8_edafc62d94848191ab7289d32d3e04b7`.
- Native visual pose sheet: `Tarot_05_Larry_Pose_QA.png` (Library item `libfile_fde3_f-416fc9632944819180060f02a094e93a_edafc62d94848191ab7289d32d3e04b7`).
- Binary remains exact in Library due the 40 MB connector text transport boundary. When materializing to repo, verify SHA and place the binary at `res://assets/characters/tarot_05_larry_the_llama_rigged.glb`. Do not substitute normal Larry or rewrite textures/fidelity to fit transport. No release or live actor binding was performed.
- Blender 4.3.2 reimport: 379,050 UV-split mesh vertices, 500,000 triangles, 37 joints, no unweighted vertices, maximum normalized error 1.57e-7. Exact original embedded texture. 17 sampled frames per action, zero severe strain edges (>2× and >1cm), worst 99th-percentile ratio 1.016 idle and 1.126 walk. Endpoint mesh displacement exactly 0 for both clips. Stationary root. Four actual hoof ranges 4.59–8.24 cm. Hind hoof dipping reduced from ~4.15 cm in the first take to about 0.5 mm against measured source floor in grounded final. Reviewed textured front and side silhouettes. The current ground-contact result is for these sampled in-place cycles, not terrain traversal.
- Godot 4.8 direct GLTFDocument import 30/30, skin joints/binds, named idle and walk clips, actual foreleg movement, closed endpoints and stationary root.

```bash
blender --background --factory-startup --python verify_character.py -- \
  --asset /path/to/tarot_05_larry_the_llama_rigged.glb \
  --texture /path/to/Meshy_AI_Larry_the_Llama_20261224_texture.png \
  --out /tmp/tarot_05_larry_poses.png

godot --headless --path godot_fixture --script res://test.gd -- \
  /absolute/path/to/tarot_05_larry_the_llama_rigged.glb
```

**Pending**: materialize exact binary to repository via authorized binary transport; rendered full-world encounter/physics, boss-specific attack animation and facial performance remain future tasks. Do not register Tarot #5 in campaign progression until those live checks are complete.
