# Capture creature rigs: first-pass anatomical readiness (not gameplay)
Preserve each previously verified static asset and original source PNG unchanged. Rigged variants live in a distinct `rig/` folder, use the static texture directly, and have editable local Blender masters independent of native runtime glTF. No live placement, capture mechanics, hitboxes, attack rules or Tarot associations are implemented. Future inventory remains per-player.

## Niu Hu the Crushing Chasm
36 named controls fitted to the actual asymmetric sculpture: pelvis/spine/chest, neck/head, jaw, ears/horns, independent fore and hind upper/lower/paw/claws, five-section raised tail. The dynamic controls use welded-position weight smoothing, with eight normalized native influences and no topology/UV rewrite. Non-deforming root and rigid horns are roles for future animation refinement; this is not an extreme-joint/full facial animation certification.

- Native source derivative: `res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/rig/niu_hu_crushing_chasm_rig.gltf`.
- Static/rig rest geometry and UV parity checked bidirectionally at max 7.08e-8, exact 180,000 triangle count, **zero canonical triangle connectivity mismatches**. Exact original SHA-256 albedo 9772a594b859c0786ed371475c09ca24c5fda98f98cbc14a5ce37bc45bba0818 referenced from static folder, no duplicate/re-encoded color.
- **Niu Hu — Idle Breathing**, **Niu Hu — Raised Paw Preview**. Both are first-pass readiness clips, not gameplay attacks, full walk or locomotion. 18 Blender sampled poses: zero edge ratios >1.6× for edges longer than .002 source units; worst 1.494×. Full sampled metrics in `docs/capture_rig_qa/niu_hu_metrics.json`.
- Actual Godot 4.8: 15/15 checks headless, 17/17 with native visual render and review. Quantized native rest bind error 0.000113 (under 0.00025 units), normalized weights max error .000107. Idle actual skin displacement .0292 units, paw preview .0111. Native CPU skin checks 516,062 non-tiny triangle-edge instances at each sampled moving pose; zero severe >1.6×, peak ratios 1.487 and 1.220. Neutral source remains byte-identical and unchanged.
- Verify `godot --headless --path . --script tests/capture_beast_rig_qa.gd -- niu_hu_crushing_chasm`.
- Reproduction scripts under `tools/asset_intake/capture_rigs/`: fit from verified GLB, neutral source parity, and standard aligned externalization. The embedded PNG produced by Blender equals the exact static texture; after externalization the glTF image references `../niu_hu_crushing_chasm_original_albedo.png` and redundant PNG is excluded.

Pending: individualized Fox, Bellwraith, Fengxi, Xianhe; separate device plaque for future equipped form. Continued refinement of independent joint motion and more extreme poses is still required.
