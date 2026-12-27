# Gameplay and CPU / GPU audit (pre-release)

Source main 662967b3943bd8074bdc69f7ea8eeb631aedc84b. Native Godot 4.8 headless tests are **not GPU/visual playtests or physical-device benchmarks**. Headless CPU process/physics intervals and wall frame intervals are reported separately; simulation is fixed 60 Hz, the VM is not the target hardware, and direct source asset imports are local generated QA files, never source changes.

Compact native retakes: walking/split camera **12/12**, original lookout geometry/visibility boundaries **579/579** (35 exact hill mesh pairs, 125 houses, 36 landmarks, 113 actual camera frustum samples), randomized side-job schedule **33/33**, runtime graphics/material/occlusion/budget switches **30/30**. The first two preserve authored source geometry and original camera obstruction handling, not a visual screen capture. Existing teardown resource warnings in scoped fixtures are not live traversal errors.

The exact Alf farm is 72 plants, not a giant instance-count bottleneck. A native source field with genuine brush motion, shader custom-data updates and whistle recovery measured 1,800 active passes: p50 0.045 ms, p95 0.067 ms, p99 0.106 ms, max 0.197 ms, idle average 0.0074 ms on this machine. It flattened 48 crops and restored every one. This bounded CPU cost does not justify a risky rewrite/simulation change. Reproduction: `tests/pre_release_crop_cpu_scope.gd`.

## CPU vs rendering workload census
- Jolt 60 Hz physics. Do not mutate scene/physics bodies from arbitrary worker threads.
- Detached startup work uses Main's worker and pooled mesh generation in `land/baked_land.gd` and `land/dress.gd`; Lawn has up to 24 queued worker tile tasks with 3 owner-thread mesh mounts per frame. Cast JPEG encoding is a WorkerThreadPool task, not an NPC preload.
- Native NPC resource loading is threaded; residency is camera/player-sensitive. At most 1 outstanding resource path, 2 mounts and 4 releases per tick. These are deliberate resource/scene admission caps, **not a global two-CPU-core cap**. More pending loads can increase peak memory and per-frame mount pressure. Existing title/vista resources use threaded loading too.
- Mesh merging, spatial MultiMesh batches, shader-driven sway/wind, per-instance vertex/custom-data material deformation and GPU draw/LOD/occlusion already exist. No need to turn all simulation into GPU work. Source census found 56 explicit CPU-particle construction sites, zero GPUParticles3D construction sites; mobile settings currently select GL Compatibility. A rendered platform-specific GPU particle comparison should preserve exact appearance, collision-triggered gameplay, and renderer fallback; headless counters cannot prove it. Existing decorative particle sleep is opt-in and should not be indiscriminately enabled after QA.
- No hard global thread-count setting in the reviewed project.godot. The engine worker pool's configured low-priority budget and critical pure-data scheduling are separate from renderer/physics use. Root's independently measured worker probe handles that improvement.

## Actual Main audit
`tests/pre_release_gameplay_audit.gd` uses the real staged title and fresh adventure picker, native hut and active camera, original OG lookout and selected checkpoint micro-routes in Jade, Bee Cave, Cloud Dock, mountain, summit. Relocations between route slices are explicit fixture placements or actual checkpoint respawns, not a claim of continuous mountain traversal. The camera-lens sphere and finite transform checks are geometric; nearby model/offer layers and local child typed replies are inspected without any microphone capture. Audit overhead/diagnostics have their own phase labels. Per-frame JSONL has wall/process/physics metrics, active position/camera, node/heap counts and sampled model residency deltas. Percentiles and top three positional spikes are logged per phase. Run with isolated XDG data/config/cache and `--fixed-fps 60 -- --staged-title-startup`; never use a player's existing save for this fixture.

First full route pass: title shell visible 6.43s, detached build 92.56s after worker start, registration 10.41s, world ready 109.11s, one builder, authentic opening ready. Fresh hut title-to-play passed; actual field/road micro-routes sampled with native collision and camera. **44/44 assertions passed**. Hut rear motion grounded 150/150; OG lookout 3.04m grounded 33/33; West approach 5.06m (35/49 grounded due slope), Jade market 5.10m 51/51 grounded, Bee cave mouth 5.11m 50/50, cave floor 5.03m 53/53, Glacier 5.07m 59/59, Cloud approach 0.70m grounded150/150 (west probe met normal blockage; no full dock traverse claim), Lantern Pass 5.07m 59/59. No one-tick warp or sampled camera lens-sphere collision; nearby character transforms finite. Resident NPC count hut 9→7 /225, original lookout12/225, West22/225, Jade27/225, cave floor16/225, Glacier17/225, Cloud10/225. Actual daughter naturally appeared in Lantern and in Jade, real near local typed reply used a genuine recorded stream with microphone OFF. Random available markers did not happen to appear during bounded Lantern/Jade attempts; no marker availability asserted; compact scheduler/previous dedicated LAN marker tests are separate.

Limits: ferry at Cloud did not naturally return within the bounded 25 simulation-second wait, so no new ride assertion. BearPeak checkpoint actual body coordinates matched target within 3 cm but the test's combined on-floor/unfrozen admission predicate did not pass; no summit walking claim. Two split cameras were independently active with finite camera and nearby model transforms after summit arrival. One QA-generated Mayor extracted texture UID warning correctly fell back to real resource path; no live script errors logged. This is ordinary/fallback source profile, not the final certified physical streamed package, and not device FPS. A first-run instrument buffer was inadvertently capped globally at 16k frames and filled during the unpaced loading loop; that first pass established actual gameplay correctness but **not per-region CPU percentiles**. Its exact source and log are retained separately. Corrected audit uses a per-phase cap and a startup sampling stride; `--audit-profile-only` repeats shorter actual movement samples without rerunning the already-proven dialogue/marker/ferry wait. Never reinterpret first-pass loading numbers as gameplay data.


## Corrected actual profile retake
Native actual title→hut again; world ready 116.0 s (101.1 s detached after title worker start; 9.85 s registration). Same ordinary/fallback source and forced mobile-budget headless profile, not final streamed package. **44/44** checks passed. The randomly available Tiny marker appeared at the OG lookout; Innkeeper Bo and Old Wen markers appeared at Lantern Pass. Their real live actor/source visibility, finite transforms, and per-seat camera layers passed. First run's actual recorded daughter typed reply remains a separate positive test. Summit checkpoint coordinate was again reached within 3cm but the combined grounding/admission predicate was not met: settled/second viewport samples are not summit traversal verification. Retake intentionally skips the prior bounded ferry/typed-dialogue repetitions.

Actual monotonic wall intervals in ms; Godot process/physics monitors are sampled **latest exposed values**, possibly stale/repeated and not exact individual call attribution. Numbers below are p50/p95/p99/max across each native gameplay micro-route phase.

| Route | n | Wall p50 | p95 | p99 | Max | Engine process p95 | Engine physics p95 |
|---|---:|---:|---:|---:|---:|---:|---:|
| hut_wake | 402 | 19.61 | 34.99 | 49.99 | 174.05 | 421.60 | 67.16 |
| hut_idle | 120 | 16.14 | 24.76 | 32.79 | 35.85 | 47.18 | 25.51 |
| hut_rear_camera_walk | 150 | 18.67 | 28.71 | 110.97 | 138.11 | 101.78 | 121.48 |
| og_lookout_walk | 33 | 22.38 | 27.05 | 28.41 | 28.41 | 65.44 | 23.22 |
| og_lookout_settled | 80 | 23.96 | 30.19 | 52.14 | 52.14 | 65.44 | 23.22 |
| west_jade_approach_walk | 49 | 30.94 | 73.57 | 79.15 | 79.15 | 83.34 | 43.57 |
| west_jade_approach_settled | 80 | 22.98 | 53.25 | 63.77 | 63.77 | 48.92 | 43.45 |
| jade_market_walk | 51 | 27.25 | 40.16 | 65.31 | 65.31 | 27.65 | 26.90 |
| jade_market_settled | 80 | 25.09 | 36.70 | 116.06 | 116.06 | 89.27 | 48.54 |
| bee_cave_mouth_walk | 50 | 24.04 | 34.58 | 36.50 | 36.50 | 21.38 | 39.27 |
| bee_cave_floor_walk | 53 | 26.41 | 39.27 | 39.91 | 39.91 | 58.90 | 35.89 |
| glacier_road_walk | 59 | 27.53 | 54.64 | 110.10 | 110.10 | 22.97 | 97.85 |
| cloud_dock_walk | 150 | 25.73 | 34.48 | 46.38 | 49.33 | 32.52 | 32.77 |
| mountain_road_walk | 59 | 27.28 | 39.54 | 44.09 | 44.09 | 20.07 | 38.30 |
| mountain_road_settled | 80 | 25.26 | 31.42 | 40.43 | 40.43 | 21.77 | 24.30 |
| summit_checkpoint_settled | 120 | 16.96 | 23.75 | 30.33 | 32.20 | 22.49 | 13.33 |
| split_summit | 180 | 17.35 | 23.29 | 34.94 | 44.17 | 18.16 | 27.69 |


### Active spike metadata and attribution boundary
- Hut wake at (-288.05,-27.73,-15.35): 174.05ms; exact node delta0, tracked heap delta0; sampled residency2, no mount/release or pending request change. Neighboring wall frames 27.2 and23.4ms.
- Bear checkpoint arrival at (1.17,192.97,-923.99): 159.97ms; exact node delta0, heap +0.01MiB, sampled resident13, pending0, no sampled mount/release change. Fixture respawn transition is not ordinary walking.
- Hut rear-motion at (-288.05,-27.73,-14.42): 138.11ms then110.97ms, same physical position (blocked by a hut boundary), exact node/heap delta0, sampled resident13, pending0/no sampled mount/release delta. Native geometry camera probe passed and earlier scoped actual backward controls showed zero yaw drift; no claim of eliminating all frame stutter.
- Jade market settled at (-118.10,-31.48,-100.82): 116.06ms, exact node delta0, heap -0.01MiB, sampled resident21/pending0 with same counters; neighbors32.4/25.2ms.
- Glacier road near checkpoint at (86.10,33.13,-27.13): 110.10ms, exact node/heap delta0, sampled resident5/pending0/same counters. West approach worst79.15ms had stable immediate counts at peak but increasing residency/node counts elsewhere in that contiguous transition.

These peaks do **not** demonstrate an NPC-load stall: counters are sampled every 15 frames and wall timing covers the complete engine iteration. Scheduler/worker contention, periodic scene scans, native physics, allocation churn without net change and other work remain possible. Source paths worth timing next: actual Main process's `npc_visual_stream.tick`, `far_rest.tick`, speed/blob/weather; FarRest's per-frame viewport snapshot/rig wake + bounded prop passes and per-.4s NPC scan; Lawn's per-.25s planning and up to three owner-thread tile geometry mounts; actual Pet physics/move-and-slide and safe terrain contact; quest/offer processing. A test-only per-call timing probe plus worker pending/completion counters would distinguish those from VM scheduling instead of guessing from a stale engine monitor or changing physics/render thread safety. The current profile identifies where to prioritize, not a causal diagnosis for every stall.

## Scoped adaptive NPC asynchronous request budget
Same exact ten native imported source models and at most two owner-thread mounts/tick, separate fresh processes; authentic scenes and idle actions passed in all variants. Warm baseline retake reduces OS page-cache bias. Headless tracked engine memory is not total OS/GPU residency.

| Outstanding unique paths | All 10 resident | First model | Wall p95 / p99 / max | Engine peak tracked |
|---|---:|---:|---|---:|
| 1 initial | 406.74ms | 19.80ms | 10.11 / 70.21 / 120.52ms | 213.15MiB |
| 1 warm retake | 325.76ms | 23.53ms | 6.85 / 15.79 / 18.76ms | 213.15MiB |
| 2 | 144.78ms | 19.26ms | 8.52 / 12.74 / 12.74ms | 213.14MiB |
| 4 | 103.33ms | 37.77ms | 17.64 / 22.59 / 22.59ms | 213.13MiB |

Two independent paths are the conservative measured throughput/latency choice; four increases frame/mount pressure. Candidate automatically selects two only on a desktop with at least eight logical CPUs and four GiB *currently available RAM*, with mobile, handheld, lightweight/plain and forced mobile profiles remaining at one. Missing/low memory fails conservatively; refresh every two seconds; downshift drains existing requests without cancellation. Two mounts and four releases per tick remain exact. A second already-loaded path remains leased when the first consumes both mount slots instead of being fetched/dropped/re-requested. Native deterministic policy, path deduplication, simultaneous ready requests, cap downshift, exact five original rig/idle mounts, all-player eviction and original actor remount passed **14/14**. Separate device memory/performance and actual rendered comparisons before any more aggressive cap.

Reproduction of the measured cap-only comparison: in a disposable imported project create `tests/visual_stream_candidate_2.gd` and `tests/visual_stream_candidate_4.gd` from the **base** `scripts/visual_stream.gd` with only `const REQUESTS:=1` replaced by 2 or 4. Run `tests/pre_release_visual_load_scope.gd` with `AUDIT_QUEUE_VARIANT=1,2,4` in separate processes and warmed baseline again. The production adaptive candidate itself uses `AUDIT_QUEUE_VARIANT=auto`. `tests/adaptive_npc_request_qa.gd` exercises the real adaptive candidate rather than copying alternate production files.

Actual automatic candidate retake on the nine-logical-CPU VM with ~5.4 GB available: selected two pending, all ten native source/idle scenes resident in **165.98 ms**, first15.81ms, wall p95/p99/max4.23/10.30/15.22ms, tracked heap peak216.09MiB (about 3MiB above the cap-only variants in this isolated test). Existing full NPC residency regression **20/20** on the adaptive source (two elevations, source/animation identity, original actor/costume/clock, final shared mesh release, source path uncached, story claim retained). No claim of all gameplay spikes fixed. The owner-requested version policy is to combine tested development changes for **v0.5.5** and notify before publishing, not create a release for this isolated optimization or audit.

**Version roadmap:** remain on 0.5.x until the opening story is much closer to final; 0.6.0 is reserved for that milestone. Notify the owner before v0.5.5 publication.
