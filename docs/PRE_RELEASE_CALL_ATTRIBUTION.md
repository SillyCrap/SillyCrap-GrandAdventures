# Pre-release native frame call attribution (Dec 26)
Baseline main `05a2f3d7c7fb71d8be3d8f7fbb9972e147be9308`. Native Godot 4.8 headless source checkout, disposable save, forced mobile budget (not a certified physically streamed platform package). QA-only wrappers instrumented 76 owner-thread callback/helper sites across 54 source scripts. The only timing code is in the disposable checkout; do **not** commit those production script rewrites. Reproduction: copy the three test scripts and instrumentation generator into an isolated current source checkout, run `python tests/instrument_frame_attribution.py .`, then `XDG_DATA_HOME=/tmp/unique-audit godot --headless --path . -s res://tests/pre_release_call_attribution.gd -- --staged-title-startup --audit-profile-only`. Summarize the generated user data JSONL with `python tests/summarize_frame_attribution.py PATH/call_attribution.jsonl`.

Actual title→hut→West Pass→Jade market→Glacier road: 17/17 scoped native checks; real title selected save and genuine Pet controls, explicit fixture relocation to native checkpoints between areas (not continuous route traversal), finite active camera/model, no sampled lens collision, no one-tick warp. All 870 active sampled frames recorded; 42 exceeded 50ms. Initial title 6.01s, detached build 89.63s, registration 8.97s, ready 104.33s. CPU only; no rendered GPU/device FPS claim.

| Active sample | frames | wall p50 | p95 | p99/max |
|---|---:|---:|---:|---:|
| Hut wake |345|16.95|29.37|55.89/98.63|
| Hut idle |101|18.38|32.06|37.94/44.90|
| Hut rear movement |147|16.04|25.65|39.88/47.27|
| Hut rear settled |84|15.93|20.99|27.69/27.69|
| West walk |25|27.90|58.79|136.97/136.97|
| West settled |54|19.43|43.63|54.68/54.68|
| Jade walk |22|36.63|54.59|59.38/59.38|
| Jade settled |34|29.22|88.77|91.04/91.04|
| Glacier walk |13|71.29|117.09|117.09/117.09|
| Glacier settled |22|47.20|104.82|184.66/184.66|

Wall milliseconds. Small samples particularly Glacier; instrumentation itself adds overhead. Timing records include per-call inclusive total/max/count and outermost union to avoid double-counting nested wrappers. Calls run between process-frame signals; latest exposed engine monitor values need not correspond to exact same frame. A covered duration is elapsed wall duration inside a callback, not guaranteed CPU execution time. Residual can include other callbacks, engine physics/native/render-server work, OS/VM scheduling or frame pacing. Do not identify it as a proven scheduler gap; no external native CPU profiler or physical GPU measurement was run.

- Median nonspike (828 samples): 6.22ms covered, 10.99ms residual, 1 physics tick; slow frames: 33.01ms covered, 42.28ms residual, 5 physics ticks. Increased catch-up explains why ordinary per-tick costs accumulate in slow frames; not proof they caused initial stall.
- Glacier settled worst 184.66ms: 84.76ms covered, 99.90ms residual; one quests callback 38.13ms (normal maximum 1.88ms; not recurring), 7 LandLife calls 10.07ms total, 7 scarf updates 6.33ms. Cannot identify a quest subcall or explain remaining 99.9ms.
- West 136.97ms: 35.73ms covered, 101.23ms residual, no one large script call. Glacier walk 117.09ms: 50.66ms covered, 66.44ms residual.
- Hut 64.97ms: source NPC visual-stream tick 30.21ms, FarRest 6.85ms, confirms a real hitch can occur even after improved loading request policy. Other hut wake spikes had smaller distributed calls.
- LandLife contact/water/footwork aggregated median 0.65ms ordinary versus 6.64ms slow frames; max ordinary 5.98ms, slow 17.10ms. Actual scarf median 0.85/4.53ms; narrator daughter can reach 1.5ms each catch-up physics tick. Preserve their actual simulation and visual fidelity; no speculative disable.
- Lawn tile mount aggregated max 2.67ms ordinary and 0.93ms over50ms samples. Not the major source observed here. FarRest max 7.18ms in slow frames; real NPC mount, periodic scans, engine/physics/native work remain candidates for target-device profiling.

## Narrow follow-up
LandLife now collects nonempty water owners and their inverse transforms once per physics tick instead of testing every region per eligible actor, and reuses the already acquired ordered land owner group for underfoot lookup. No dry/wet threshold, water depth formula, traction, surface heights, footsteps, particles, brushes, static colliders or physics timestep changed. Existing water query ordering and owner transforms unchanged. The native parity fixture uses actual Godot water query/Path/ground for rivers and both drawn and round lakes, transformed owners, repositioning, and exact 2500 probes; 5/5 checks. Repeated alternating 24-actor/25-region fixture warmed median 0.684→0.485ms/tick, 29% lower query duration. Not a whole frame improvement and not all hitch resolution. 
Existing land proximity 9/9 (10,156 exact probes, 230 actors, 25 regions), and native contact-rest 10/10 pass with the one missing `stream_visual=false` property added to its stale Villager fixture (production FarRest unchanged). Full-world water-contact test deliberately stopped before another expensive world load; the separate WorldWaterContact/rigid-body splash system was not altered or reverified in this follow-up. Earlier complete pre-release route audit and this attribution both precede the narrow follow-up; no claim that it fixes observed peaks.
