# Narrator articulation retake — review-only native authoring

These are separate review derivatives of the previously verified procedural Blender rigs, **not replacements for the existing gameplay dialogue, salute, shadow, facial or attack clips**. Original source models remained untouched. The daughter’s staff is attached to her backpack; this retake does not invent a hand grip.

## Reproduction

Use Blender 4.3.2 native bpy and the existing `rig_character.py` common helper, not direct GLB data edits. Source input must be the verified earlier authoring GLB, not an arbitrary production GLB. The matched repository profile names are `tools/blender/rig_profiles/narrator_daughter.json` (SHA256 `3994a0e28224f4c3acc926180de14563577b65b5815a782cc7a48c1aedf67188`) and `narrator_son.json` (`89a4eb283dff8a7a513eb413f46c3e49e209589b60e99e6da7cd97cbb9425980`).

```
blender -b -t 2 --python-exit-code 1 --python retake_narrator.py -- --source narrator_daughter_rigged.glb --profile narrator_daughter.json --shared-script rig_character.py --output narrator_daughter_articulation_v1.glb
blender -b -t 2 --python-exit-code 1 --python retake_narrator.py -- --source narrator_son_rigged.glb --profile narrator_son.json --shared-script rig_character.py --output narrator_son_articulation_v4.glb --repair-shoulder --repair-edge-neighborhood
blender -b -t 2 --python-exit-code 1 --python audit_narrator_contact.py -- --models BEFORE.glb AFTER.glb --output before_after.json
python audit_asset_identity.py BEFORE.glb AFTER.glb asset_identity.json
blender -b -t 2 --python-exit-code 1 --python render_ground_comparison.py -- --before BEFORE.glb --after AFTER.glb --output-prefix comparison_
```

## Actual independent native reimport results

| Character | Knee flex range before→after | Elbow flex range before→after | Hip-to-ankle extension range | Stance sole vertical drift | Stance sole travel line RMSE | Residual severe idle/walk |
|---|---|---|---|---|---|---|
| Daughter | 10.80/10.74° → 38.46/38.43° | 0.476/0.368° → 28.94/28.94° | 2.39→9.18cm | 70/72mm → .001mm | 103.6/102.8mm → .001mm | 0/0 |
| Son | 10.80/10.74° → 33.38/33.29° | 1.54/1.68° → 28.94/28.94° | 2.04→6.19cm | 58/43mm → .002mm | 82.9/81.6mm → 0mm | 0/1 |

True weighted sole **minimum** is preserved exactly at stance (actual rest-minimum delta 0m), not the centroid-based older `stance_ground_min_delta_m` field. Daughter old −8mm value was relative to the rest sole centroid; it was not actual floor penetration. Both use actual hip/knee/ankle heads, not misleading bone tails; 58% stance with constant relative rearward motion, lifted Hermite recovery and pelvis/shoulder counter-motion. Root, ankle and wrist seam closure exact; `idle` 1–60 and `walk` 1–30 at 30fps; zero unweighted verts. Both have exact decoded texture pixels, triangle count, morph vertex target names and skin joint counts unchanged. Daughter 68 controls, son 53 controls. Son retains **one** severe localized walk edge, maximum growth 22.1mm; final localized right shoulder seam repair affected ten vertices across four measured edges, motion not attenuated. Do not call Son production-clean. Real gameplay/device integration and animation polish remain separate.

## Artifacts and evidence

- `narrator_daughter_articulation_v1.glb`: SHA256 `d4738f3684bb3bc63c2eebc4078dfd19607f851a9b2701423d4acdb94ab75f70`; input `5a8b025528ab27a0ef34faa5e830369fb9e470d0387cd3ccc484e0631312fc56`.
- `narrator_son_articulation_v4.glb`: SHA256 `c366f3e9e24a45e31e77709eb57f38c37aa6e4be2ab1ae70d8b0d881185ab958`; input `78470a4807f419dfc68039b10c4d73101e4f954e5430f3330719849385d85e37`.
- `Daughter-Articulation-Before-After.mp4`, `Son-Articulation-Before-After.mp4`: real full resolution meshes in a shared fixed native 840x546 30fps workbench scene, repeating each actual 30-frame clip four times, no interpolated movement; Son is marked review-only.
- Native report/logs: `narrator_daughter_articulation_v1.retake.json`, `narrator_son_articulation_v4.retake.json`, `daughter_contact_before_after.json`, corrected `son_contact_before_after_and_daughter_floor_reference.json`, `daughter_asset_identity.json`, `son_asset_identity.json`, `daughter_retake.log`, `son_retake_v4.log`.
- Three rejected generated scratch Son GLBs reclaimed after preserving SHA/report/log and verifying retained exact source/selected outputs (`rejected_derivative_reclamation.json`).
