# Shadow-Wing Crane Xianhe — native suspended motion variant

The original 45-control first-pass rig remains unchanged. This separate native resource adds an authored-looking periodic heavy-wingbeat and watchful scan to source-open wings without attempting a generic walking cycle: both long legs are already sculpted in different dangling poses. This is **isolated animation readiness**, not flight AI, actual locomotion, attack, full facial animation, capture, world placement or release.

**Resource:** `res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_motion.gltf`.

## Source-specific cycles

- **Xianhe — Watchful Neck Scan**, 4.8 seconds. Distributed S-neck and head turn, subtle open-beak fidget without cutting the sculpt, independently lagged crest, wing-tip fidgets, chest straps and tail. Exact neutral endpoints.
- **Xianhe — Suspended Wingbeat**, 1.8 seconds. Scapula/upper/fore/wrist wing control and offset right/left timing, primary and secondary feather lag, corresponding root heave, tail and neck lag, small asymmetric dangling-foot movement. No forward translation, no assumed ground contact. Periodic endpoint values and derivatives.
- Both original source-rig readiness clips **Idle Watchful Breath** and **Wing and Feather Preview** retained byte-for-byte native channels. Actual mesh positions, normals, UV/index accessors, rest skeleton, inverse bind transforms, materials and source PNG references equal the first rig. All four original native buffers unchanged. Variant adds only two native animation tracks sets and three revised joint/weight buffer files; static/first rig and original master retained.
- Excessive first trial rejected. Restrained .40 authored angle amplitude keeps original feather shape and visible span motion. Variant-only local welded graph repair changed 2,040 weighted positions / 6,629 raw rows (2.43% of 272,717 native attribute rows); all other joint/weight rows byte-identical to the first rig. Zero geometry reconstruction or retopology; original 179,795 source-derived triangles remain.

## Native and pose QA

- Full-row linear skin: 84 sampled poses (21 per clip) × 533,268 measured triangle-edge instances ≥.002 model units; no severe extension >1.6× or compression <.6×. Suspended Wingbeat largest movement .25787 model units; ratio range .63326–1.54321. Watchful scan .03697, ratio .72666–1.18688; prior breathing and wing preview remain zero severe. Full source animation endpoint position closure <1e-12 numerical.
- Godot 4.8 fresh import, actual native skeleton/skin/AnimationPlayer and original source texture: **72/72 headless**; **76/76 graphical**. 28 sampled actual poses across all four clips, 533,262 measured edges each, no severe. Native wingbeat peak displacement .24767 model units; ratio sampled .64328–1.53284. New loop endpoint closure ≤3.12e-7; native neutral bind deviation ≤.000095.
- Actual native graphical review: both cycles at .25 and .75, three-quarter, side and rear (12 rendered native images); feather spans, tail, chest strap, source open beak, armor and asymmetric leg pose retained. No major visible new clipping in reviewed views. Scoped visual/strain audit is not full swept collision certification or performance measurement.

## Reproduction

Generate sibling scene from the already verified first rig (no large OBJ conversion):
```sh
python tools/asset_intake/capture_xianhe/make_motion.py <first-rig.gltf> <output-dir>/shadow_wing_crane_xianhe_motion.gltf .40
python tools/asset_intake/capture_xianhe/refine_motion_skin.py <output-dir>/shadow_wing_crane_xianhe_motion.gltf <first-rig-buffer-dir>
python tools/asset_intake/capture_xianhe/motion_strain.py <output-dir>/shadow_wing_crane_xianhe_motion.gltf <first-rig-buffer-dir>
```
The refinement script operates only on a freshly generated motion variant. Place the resulting glTF and buffers beside the first-rig glTF; original parent texture path is shared. Native smoke:
```sh
godot --headless --path . --editor --import
godot --headless --path . --script tests/xianhe_motion_qa.gd -- shadow_wing_crane_xianhe
# A graphical display, optional trailing render.
godot --path . --script tests/xianhe_motion_qa.gd -- shadow_wing_crane_xianhe render
godot --path . --script tools/qa/xianhe_motion_views.gd
```
The exact source sculpt is not a grounded walking pose. Further motion at larger wing angles, deliberate takeoff/landing, full gait/foot contacts, attack and gameplay all require separate source-specific QA and owner-defined integration.
