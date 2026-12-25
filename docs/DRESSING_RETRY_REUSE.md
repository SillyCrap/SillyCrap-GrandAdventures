# Dressing placement retries — deterministic scene reuse

## Scope
`Dressing.put` previously built a full copy of the same Kit scene/collision resource for each rejected candidate offset (as many as nine copies), then freed it. The new loop makes the exact same ground rays and fit checks in the same order, retaining one manufactured candidate per call. A rejected node is **removed from the tree** before the next ground ray, so its collision or mesh cannot affect another candidate query. The same instance is reattached at the next grounded point. The surviving copy keeps its original geometry/material/collision and transform; all failed candidates are freed. No offscreen visuals removed, no LOD tuning, no streaming changes, no shared collision Shape resource, no world coordinates/checkpoints/terrain changes.

Current authored Dressing pieces are static imported kit decor. Code for patrol clearance, ground support, corner checks, ring fallback, and all placement positions untouched. Reuse is per call only, with no static cross-thread cache or lifetime coupling.

## Native regression and timing
`tests/dressing_retry_qa.gd` and `tests/dressing_retry_fixture.gd` use the exact repository `assets/models/kit/stairs_stone2.glb` (Git blob `8c86dcd398cbc0fda74c67f0f543447f1b8d110a`, 6,186 mesh collision points) through native Godot 4.8 `GLTFDocument`, avoiding editor/import config. A source-text guard binds the tested optimized retry body to the production function. The fixture reproduces the existing Kit scene instance, transformed bounds and box/triangle-shape construction, and exact ground/fit/box logic; patrol lane is disabled in this local synthetic fixture, because its production code is unchanged. Real static blockers force two rejected positions; both loops choose the same third position. Additional first-try, all-nine-rejected, and no-ground tests cover box, mesh and decorative variants.

Strict run **114/114** passed: identical placed/skipped state, sampled ground heights, fit ordering, final transforms, source mesh/material references, exact collision shapes/triangle faces, direct-space contact rays, and final children (no leaked rejected shape). Three attempted allocations→one when third fit; nine→one for full rejection; first-try and no-ground counts unchanged.

Forced-all-nine-rejected construction microbenchmark, 50 placement attempts per timing batch (median of four):
- Box 10,004 µs baseline → 4,053 µs reuse (~2.47×).
- Native exact mesh 1,022,954 µs baseline → 113,574 µs reuse (~9.0×).

Timing deliberately forces rejection to bound worst-case wasted construction; it is **not** a whole-world startup or FPS estimate, and actual dressing traffic may have fewer failed offsets. Full world end-to-end and Steam Deck measurements remain pending.

A separate face-cache prototype was rejected: raw per-mesh triangle-face caching with fresh independent collision shapes passed correctness but did not improve median native timing (240 shapes: 270 ms baseline vs 277 ms cache). No cache change was adopted.

Run:
```
godot --headless --script tests/dressing_retry_qa.gd
```
