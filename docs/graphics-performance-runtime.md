# Advanced performance: actual runtime opt-ins

These independent saved Graphics > Advanced controls supersede the earlier QA-only panel and environment-variable waterfall notes. Both default OFF for new and existing saves, deliberately, until rendered hardware tests can compare fidelity. Existing Asset Physics and Snow Footprints, FSR2.2, static batching, authored visibility ranges, HLOD, collision, quests, and NPC/rig rest are preserved.

- **Distant Effects Rest (Test):** only the previously tagged continuous decorative CPU waterfall emitters qualify. FarRest combines the existing player/leased cameras and the actual active same-world viewport inventory, including additional reaction/cinematic cameras. Missing inventory fails open. Existing range+hysteresis determines when to suspend; exact original process mode is restored on wake or toggle off. No GPU particle, gameplay cue, emitter capacity, material, transform, collision, or other process policy is modified.
- **Building Occlusion (Test):** actual Godot ArrayOccluder3D instances from disconnected, inset solid panels of authored Architecture.house/ClosedRoom.shell. Never use a house AABB, doorway, glass, or rock bound. Native exact triangle verification, strict 1.8cm panel inset, mesh/material identity and exact snowy shader source qualification, no opaque substitution. Nodes are attached hidden and evaluated before draw. All active current perspective cameras in the same world must satisfy owner frustum containment, source cull layer, original range (fade and 6m margin), and exterior position; missing or uncertain view, geometry/material edits, source removal or disabled eligibility hide the proxy. Newly added cameras invalidate immediately. Cap 24 active owners, 24 scans and 2 certifications per frame. This conservative scope can activate less often in split-screen; it will not force a proxy on an unsafe second view. No source geometry/material, visibility, physics, opening, or collision alteration.

## Native scoped verification

Godot 4.8 native headless, actual authored architecture, LongFall, settings/SaveGame and PauseMenu; no complete world launched. Results in tools/qa/performance_runtime_verification.log:
- 30/30 actual runtime native checks (including extra viewport, live shader and mesh invalidation, independent persisted switches, unchanged original collision/material);
- 15/15 two-menu native D-pad / scroll and focus checks;
- 39/39 desktop and 39/39 handheld CPU waterfall checks, 29/29 existing NPC/rig rest checks;
- 46/46 existing FSR2 headless Forward+ API and 42/42 compatibility API, deferred-load variant to avoid autoload parse ordering.

Prior native panel geometry proof 35/35: 30 inset panels, 450 aperture rays preserved, 1,456 exterior rays with 1,380 actual panel hits behind native opaque wall; broad AABB is a negative control that blocks 450/450 aperture rays. This is CPU geometry and configuration proof, not a GPU occlusion/FPS measurement.

Physical Windows/Deck/Android validation remains required. Compare each switch independently at a fixed scene with all active local views, camera/region changes, rapid turns, and waterfall re-entry. Check the actual visible particle wake/appearance and window/door/roof silhouettes; disable either switch if an artifact occurs. No claim of GPU benefit or hardware FPS is made.
