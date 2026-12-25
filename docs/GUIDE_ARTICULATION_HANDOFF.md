# Professor Chan and Marty McFly — anatomy-specific native review retakes

The source guides retain their existing production actions and dialogue/quest roles. These are separate, in-place Blender authoring reviews; no live game asset is replaced. Both derivatives retain exact decoded embedded texture pixels, triangle counts, original rig joint counts and morph target identities, zero unweighted vertices, native reimport of clips `idle` 1–60 / `walk` 1–30 at 30fps, root position fixed and endpoint closure.

## Doc — Four-arm grounded gait

The real upper arms carry the original scroll and scanner through the existing hand attachment bones; the lower pair counter-swing with distinct elbow flex. Preserve true outward digitigrade knee bend planes, coherent (not oppositely pulling) fused coat tails, folded-wing subtle movement and antenna fidgets.

- Exact review input: earlier verified `doc_rigged.glb` SHA256 `82a59b8ab9e5b4fa49928ad05cd0d7260bd1736009f3acf194414a721eab9e5b`.
- Selected `doc_articulated_v2.glb` SHA `0b5c075bdbd9fe6a6fccd28c45abbcdcec38a3a3891b9ef8eb377eacba19a621`, 40 controls. Initial full motion 83 severe, synchronized fused coat motion 6 residual severe in walk (idle 0); one final local edge patch worsened 6→15, rejected. Do not call clean or production-ready; maximum measured edge growth 17.1mm.
- Actual native reimport: lower elbows 0.098°→19.96° each, upper elbows effectively 0°→11.98° each, knees ~3°→14.89°/14.52°, folded wings .43°→5.13°. Prop local orientation drift 0°. Real ~5cm treadmill stroke, sole stance y-line RMSE14mm→0.027/0.006mm, vertical drift 11.5/18.6mm→0.209/0.108mm; actual ground penetration ≤0.054mm (near numerical noise), root/sole loop zero.
- Native comparison `Doc-Articulation-Before-After.mp4` SHA `077c8bcaec47ec197c94b509773e1f7d4df53d598eaa189f164da656d6d89dda`; clear six local seams review-only label.

## Marty — Four-wing hover, not fake walking across fused legs

The exact source model has four independently fitted insect wings and fused opposing lower-leg topology; its old structural alternating gait still had 26 severe seams. The legacy `walk` slot here is a **review-only true hover**: wing powered lift, four real upper/lower hinge beats, paired leg tuck rather than tearing them in opposite directions, bent elbows, jaw/mandible and authentic costume, fixed root. Ground walking would require deliberate mesh separation; no gameplay behavior changed.

- Review input `marty_rigged.glb` SHA `79243c52f4e976a2ad2235570bed28396b9489cfb885544a8c973d36f96a9e5a`.
- Selected `marty_hover_v1.glb` SHA `482609ba81a2980e5167b331aef18ea1c5415bfe4fbe37cc9cf253116233c601`, 28 controls, zero severe idle/walk, peak body motion 14.08cm, actual native per-clip exact frames.
- Native reimport: both feet remain 6.55–9.70cm above rest floor throughout walk-slot flight; pelvis bob 2.79cm, upper wing hinges ~15.58°→27.97°, lower ~8.39°→21.97°; elbows 6.39°→19.96°, synchronized knees 4.75°→~22.5°. Root/sole endpoints exact. No contact-drift claim for flight.
- Native comparison `Marty-Articulation-Before-After.mp4` SHA `78b4acfa8d8ec38270fe347265ab4dfba2d92805918f66108467ab9e10e2a853`. Both comparisons render actual 30 native frames, 840×546, repeated 4x (120 frames, 30fps), not interpolated footage.

## Reproduction and evidence

```
blender -b -t 2 --python-exit-code 1 --python retake_guides.py -- --character doc --source doc_rigged.glb --profile doc.json --shared-script rig_character.py --output doc_articulated_v2.glb --repair-weight-seams --leg-gain .85
blender -b -t 2 --python-exit-code 1 --python retake_guides.py -- --character marty --source marty_rigged.glb --profile marty.json --shared-script rig_character.py --output marty_hover_v1.glb --repair-weight-seams --leg-gain .55
blender -b -t 2 --python-exit-code 1 --python audit_guide_motion.py -- --character doc --models BEFORE.glb AFTER.glb --output doc_motion.json
blender -b -t 2 --python-exit-code 1 --python audit_guide_motion.py -- --character marty --mode hover --models BEFORE.glb AFTER.glb --output marty_motion.json
```

Profiles exact `doc.refined.profile.json` SHA `a75f691251a27c2a88eb6476fca8acf429f6063835d4e6c27ccf02f6b513903f`, `marty.refined.profile.json` SHA `50ffe709ac42d4cfbd2a3944412babb260bed75af83e1d42539f88b55b1f44a7`, corresponding existing repository profiles `tools/blender/rig_profiles/doc.json` and `marty.json`. Common `rig_character.py`, narrator-independent `audit_asset_identity.py` and `render_ground_comparison.py` reused. Portable `retake_guides.py` SHA `c9c5f0ae1a3fa1f113230f46bbd38ebd5a17e0bb566625af309750c19c33dfae`; `audit_guide_motion.py` SHA `0ca09ddd79e1020288c8efa1408bc6e931f45a4ff9921b7973032231dd116270`.

Reports: `doc_baseline.json`, `doc_final_motion.json`, `doc_asset_identity.json`, `doc_articulated_v2.retake.json`, `doc_retake_v2.log`; `marty_baseline.json`, `marty_final_motion.json`, `marty_asset_identity.json`, `marty_hover_v1.retake.json`, `marty_retake_v1.log`. Rejected Doc v1/v3 generated scratch copies reclaimed with exact hashes/log/source retention proof in `rejected_doc_derivatives_reclamation.json`.
