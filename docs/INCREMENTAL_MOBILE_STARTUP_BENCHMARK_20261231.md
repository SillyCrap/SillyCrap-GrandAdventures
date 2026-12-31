# Controlled incremental mobile-construction benchmark — December 31, 2026

Same Windows desktop and Godot 4.8 native engine, sequential runs in two separate disposable projects and save profiles. Baseline source `ed9754be7b9e71dd04e56dd9c4308fcd99ff9404` versus final `352e894b240c381fdf2d8beba4098d765be9ebf8`, exactly six applied incremental commits (Monk, Lawn, LandSkin, Saddle, Jade/Bog far meshes, LandDress sharing). The baseline already contained earlier optimization rounds; this is **not** a 0.5.7 official-release comparison or an Android hardware benchmark.

All four actual Main named New/Continue runs exited 0. The headless source engine ran the exact mobile main-thread construction guard, lite/plain quality 1, ordinary spawn-local selection, one world build and no unsigned physical stream admission. Same actual home geometry and saved checkpoint center `(-275.5,-27.2426,-11.5)`, same original P1 seat pad `(-274,-26.73923,-11.05)`, five native registered pads and identical actual saved-home character placement. Fresh runs included actual opening Stiffles and Larry wake completion. Continue used the real title selected saved-home row after separate process restart.

| Actual native metric | Baseline New | Final New | Baseline Continue | Final Continue |
|---|---:|---:|---:|---:|
| Selected → gameplay | 93.689 s | 78.845 s | 93.379 s | 75.391 s |
| Selected → native Ready | 93.926 s | 79.028 s | 93.636 s | 75.650 s |
| Selected → opening complete | 100.162 s | 85.343 s | already restored | already restored |
| Detached world construction | 83.489 s | 70.268 s | 82.896 s | 66.823 s |
| Peak engine static allocations (bytes) | 2,232,681,734 | 2,068,727,308 | 2,232,233,070 | 2,068,375,850 |
| Actual Windows Godot process peak working set (bytes) | 2,555,260,928 | 2,416,033,792 | 2,554,138,624 | 2,413,195,264 |
| Nodes at gameplay | 64,753 | 60,106 | 64,750 | 60,101 |

This round reduced selected New startup by 14.844 s (15.8%), Continue by 17.988 s (19.3%), engine peak by roughly 164 MB decimal (156 MiB) per run and Windows process peak by roughly 139–141 MB decimal. Title appearance was approximately 18.7–19.0 s in all four runs, unchanged at this precision. Engine allocations and process working set are distinct measures and neither represents phone hardware RAM/VRAM.

Actual final Monk and Saddle owners stayed cold at the home spawn, whereas baseline Monk was resident and Saddle present; Canyon, Three Lantern City, farm and unrelated ports remained cold in both. Actual native final LandDress reused 1,091 mesh references on New and 1,054 on Continue. Actual Jade/Bog original far reuse admitted 23 houses on both native Main launches; HillTeahouse and HillPavilion safely used their live original far generation (25/25 in the independent scoped native town comparison). No physical or gameplay fallback was relaxed.

The largest aggregate startup-stage retained-memory changes remain Jade/Queen/Bog and High Mountain/towns. On New, Jade/Queen/Bog aggregate increased engine static bytes by ~436.6 MB baseline vs ~419.6 MB final; High Mountain/towns by ~508.6 MB vs ~395.7 MB. The exact maximum individual owner allocation cannot be inferred from these aggregate stage boundaries. Remaining eager ordinary lower/high source terrain and Things physics, Jade opening certificate dependencies and deep mine/quest/transport scopes cannot safely be removed just by culling. Future work should finish proof and export admission of the combined signed regional physical terrain/scatter package rather than enabling unsigned collision or changing authored layout/route/quest state.

The native 60-frame headless update timing was not a rendered gaming frame benchmark: New p95 18.033→23.757 ms, Continue 26.868→27.920 ms. The preliminary real-renderer Windows process was stopped before gameplay because the mobile guard intentionally uses desktop worker construction when a native display is present; no actual render/FPS/hitch improvement is claimed. Baseline native teardown printed existing dummy-renderer resource warnings but exited 0; final New cosmetic imported UID warnings fell back to exact text paths. Both projects had 6,036 matching-name imported files, regenerated from identical authored assets in the same native version; 121 .scn binary lengths varied by 195 aggregate absolute bytes. The earlier physical OnePlus crash has not been reproduced or proven resolved on that device. A subsequent actual device build and repeated rendered/physical traversal are needed.

## Reproduction

Use two disposable project directories at the exact commits, independently imported with the same engine. Never point the fixture at player data. Set `override.cfg` custom user directories to `GA-Dot-Benchmark-Base-ed9754-HL` and `GA-Dot-Benchmark-Final-352e894-HL` respectively; both must initially have no player saves. Copy the same benchmark fixture to each project. Run each command sequentially, changing `--bench-fresh` to `--bench-continue` for the actual saved-home load in the same disposable profile. Add `--bench-final` only for the final branch's extra native stats. Do not include editor resource import in timing.

```
godot --headless --path . --script res://tests/dot_final_controlled_benchmark.gd -- --spawn-local-production-qa --mobile-main-thread-build --mobile-runtime-health-qa --qa-jade-bog-far-source --qa-harbour-far-source --bench-fresh
```

Capture native stdout stage lines and `BENCH_TITLE`, `BENCH_GAMEPLAY`, `BENCH_READY`, `BENCH_HOME`, `BENCH_DONE` and process lifetime working-set peak externally. On Windows the actual Godot child process is measured rather than just its launcher wrapper. The fixture reports no first rendered frame for headless runs. These are single-run observations, not distributions measured across repeated physical device boots.