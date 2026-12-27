# Ordinary Boxing Bear combat motion

This is the ordinary Bear actor (model key `bear`), not Tarot #8 nor Belton. Source assets/models/folk/bear.glb authenticated Git blob 527fafa012b8f15049703521692609c2449e4c03. Existing original source GLB, mesh, weights, 22 bone hierarchy and eight original animations are unchanged. Runtime loads only a separate 66 KiB AnimationLibrary and validates source bone census, rests, animation root and target tracks. Old Animation instances remain identical. Adapter returns false if the source is changed incompatibly.

| Clip | Duration (s) | Design |
|---|---:|---|
| bear_boxing_guard | .65 | Hands raised into visible guard, planted stance |
| bear_boxing_jab | .60 | Right fist snap, contact .21 |
| bear_boxing_hook | .80 | Left glove cross-body swing, contact .21 |
| bear_boxing_block | .48 | Hands protect head, recovery |
| bear_boxing_dodge | .58 | Side slip, body rotation, grounded feet |
| bear_boxing_stagger | .42 | Recoil, open stance, recovery |
| bear_escape_jump | 1.10 | Anticipation 0-.21, push .27, aerial tuck .43-.85, extends .98; world trajectory separate |
| bear_landing | .42 | Compressed landing and settle |
| bear_boxing_shuffle | .80 | Looping upright boxer guard, alternating grounded strides and weight-shift |
| bear_gorilla_run | .68 | Looping low forward-leaning charge with alternating arm drive and foot stride, not literal planted knuckles |

Install `preload("res://scripts/visual/bear_boxing_motion.gd").apply(anim, _find_skeleton(model), model_key)` immediately after basic motion mount for bear. Native playback dispatch belongs in checkpoint encounter, not normal town or Tarot actors.

## Verification

Godot 4.8 native import, native rest error < 2.4e-6, 110/110 conversion checks. Source-based adapter 23/23; wrong model rejected, duplicate installation idempotent, original animations and ten new names verified. Native glove forward displacement .122/.175 normalized metres at impact from guard for jab/hook; stance bone foot positions maintained within .0003m, escape tuck foot height .131m. Visual contact sheet is Blender rendering of authentic imported character candidate, not in-game capture. Dense Blender candidate deformation QA: 13 samples per action across 8 clips; residual high local edge expansion 102 edge/sample occurrences across the original eight combat poses vs 708 earlier before refinement, 99th percentile ratio <= 1.423, max absolute 0.04884m in escape vs 0.05796m on existing source air animation. The two added gait loops have exact native first/last keys, measured alternating foot displacement .055/.064m, original eight clips preserve all 7,216 previous key times/values exactly. Gait deformation: shuffle p99 1.312/max abs .0285m, gorilla charge p99 1.448/max abs .0555m. The stock short arms cannot plant knuckles without destructive torso folding, so the charge is a low-arm-drive stylization. This is not a fully reweighted skin, nor zero-stretch certification; current model's compressed elbow/thigh weights limit exaggeration. The visual sheet was inspected; no claim of actual gameplay combat feel without checkpoint integration tests.

## Reproduce

Run Blender 4.3+ author script with exact ordinary Bear GLB and a temporary candidate output. Run native author script under a Godot project, user args original GLB, candidate GLB, output animation library. Do not commit intermediate candidate; its imported topology is not authoritative. Keep source model exactly unchanged. QA loads ordinary source directly and validates independent runtime library.
