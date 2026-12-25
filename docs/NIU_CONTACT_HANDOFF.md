# Niu Hu — authentic eight-weight basic contact review

**Review-only, not a production replacement.** This is an anatomy-specific in-place basic locomotion candidate for Astra’s later refinement. Original native gameplay source, attack/raised-paw, contact-walk, idle and ready transition curves remain completely untouched. The previous structural review used a crouched raised left forepaw (22.7cm above hind floor) and unsafe four-weight truncation. Do not force that raised pose to ground or claim the source gameplay model was replaced.

## Exact source and native reproduction

- Actual source `assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/locomotion/niu_hu_crushing_chasm_locomotion.gltf` SHA256 `98494cb4105e10f0b129da93f99c8f9a01608b7c1d51a54163131d09f90cfc56` (two native .bin deps and original 2048px albedo SHA all matched, see `niu_original_source_identity.json`). Original source has 36 original bones and JOINTS_0/JOINTS_1 + WEIGHTS_0/WEIGHTS_1, native Ready pose at 30fps final frame 61. Original Ready mesh severe 0, edge p99 1.072, max growth 8.43mm. Original ready sole bottoms −0.697 to −0.704m, authored floor −0.7m.
- Prior generated structural source `niu_hu_crushing_chasm_rigged.glb` SHA `610e3e3f47269202b975cb29775fa6c096e1ed7b61cd99562111395c26b7a359`, used only for before-review comparison. It had 76 severe all-frame walk edges. Earlier candidate attempts were rejected: v1 rebind ready source 109 severe; v2 true original weights pre-export 5 but native reimport 480 due exporter silently truncating to four influences. v3 explicitly native exports all influences, fresh reimport matches 5; no hand-edited GLB, no source rebind.
- Selected `niu_contact_ready_v3.glb` SHA256 `01779181f83f183df060f522a81991c69020b874e03779e313caa5cd25b83508`, 37 controls (36 actual source controls plus nondeforming root), zero unweighted, exact decoded texture pixels and triangles, all original 8-influence attribute streams retained.
- Measurement input `niu_hu_crushing_chasm.json` SHA `2fbc5558e8b0b8f8f2dc683ec5a7e8874deab280fdb2734cae5af8a9fd7e7eba`, prior existing profile SHA `b24248842b5cf296652790af1f1d350c53bb50fc0ef0211b3758c615c57f510e`, sampled `niu_authentic_ready.json` SHA `a2b71c262ed5bbb06c1a7cc81f4b5aa0cd53c81cab889782e4c184afbadbfc55`. Native ready head parity achieved 0.00025mm. Sampled authentically from original ready transition, not reconstructed from a raised idle.

```
blender -b -t 2 --python-exit-code 1 --python sample_authentic_ready.py -- niu_hu_crushing_chasm.json niu_authentic_ready.json
blender -b -t 2 --python-exit-code 1 --python retake_capture_contact.py -- --anatomy niu_hu_crushing_chasm.json --shared-script rig_character.py --output niu_contact_ready_v3.glb --ready-pose niu_authentic_ready.json --ready-ground-z=-.7 --authentic-native-source --physical-sole-pitch --gait-gain .80 --secondary-gain .65
blender -b -t 2 --python-exit-code 1 --python audit_capture_contact.py -- --anatomy niu_hu_crushing_chasm.json --models niu_contact_ready_v3.glb --ground-z=-.7 --output niu_v3_all_frames.json
blender -b -t 2 --python-exit-code 1 --python render_capture_ground_comparison.py -- --before niu_hu_crushing_chasm_rigged.glb --after niu_contact_ready_v3.glb --output-prefix niu_ground_native_ --ground-z=-.7
```

`retake_capture_contact.py` SHA `f82dc200bf6047bcfa2c288e5acedb675e5f5734301ca0c15ff6406b04b0667f`, `audit_capture_contact.py` SHA `876f05a83ae0c73a938b0885993fe02f44c436318b49be5a36727e0ad8866f6b`. Native bpy bone names and actual original eight-influence weights only, separate review derivative, explicit `export_all_influences=True`; no original animation changes. Existing common helper `rig_character.py` required.

## Fresh native all-frame evidence (all 90 frames, 30fps)

Exact clips idle 1–60 and walk 1–30, roundtrip, root/vertex-loop closure zero. Walk worst severe 5, idle 0; do not claim production clean. Actual ready-based measured knee flex range fore L/R 44.88°/32.43°, hind L/R 12.21°/10.96°, grounded natural asymmetry retained. Physical whole paw lower envelope used rather than selected sole marker; the claw/pad shape is not artificially flattened. Measured correction pitch fore L 3.89°, fore R 9.98°, hind L −0.83°, hind R 10.23°.

| Paw | Actual stance min to max whole-foot floor delta (mm) | Stance vertical drift (mm) | Mean heel/mid/toe lower envelope above authored floor (mm) |
|---|---:|---:|---:|
| Fore L | −0.0005 to 11.1284 | 11.1282 | 21.59 / 2.63 / 52.98 |
| Fore R | −0.0124 to 17.2832 | 17.2958 | 17.68 / 6.99 / 8.71 |
| Hind L | −0.0015 to 0.0019 | 0.0191 | .307 / .924 / .0001 |
| Hind R | −0.0058 to −0.0016 | 0.0038 | .382 / 7.53 / −.0046 |

Hind support stable; fore supports still partially raised (especially left toe) and no claim that all paws are completely flat. Astra should refine front reach/body weight and paw pad roll with actual close-up visual checks. Retake deliberately retains real ready posture and source anatomy.

## Artifacts

- `Niu-Hu-Contact-Before-After.mp4` SHA `211de804e1857ecb9eddcfb1be78abad99b623adab7657c3e062a012a1fcda36`, genuine actual 30 native frames repeated 4x, 840×546, 30fps/120 frames, fixed authored ground plane −.7, explicit 8 weights/review-only/front support partial label. Visually inspected `niu_review_frame.png`.
- Exact original identity `niu_original_source_identity.json`; `niu_ready_audit.log`, `niu_authentic_ready_audit.json`, `niu_authentic_ready.json`; `niu_baseline_all_frames.json`, `niu_v3_all_frames.json`, `niu_v3_asset_identity.json`, `niu_contact_ready_v3.retake.json`, `niu_contact_ready_v3.log`; rejected v1/v2 native evidence retained, own derivative copies reclaimed only under parent instruction (`rejected_niu_derivatives_reclamation.json`).
- Remaining four authentic capture beasts have source-only measured profiles `phantom_blizzard_fox.json`, `thunderhorn_bellwraith.json`, `tusker_boar_demon_fengxi.json`, `shadow_wing_crane_xianhe.json` in this directory; no later native run yet. Prior structural copies all had residual severe deformation; preserve source native weights and check all-influence export before any next retake.
