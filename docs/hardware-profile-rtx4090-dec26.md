# Physical Windows profiling — Dec 26

Owner-authorized isolated real hardware: AMD Threadripper 3970X, 64 logical CPUs; NVIDIA RTX 4090 24 GB; Godot 4.8 Forward+ Vulkan, 1920×1080. Source ZIP exact 25ce3626, ordinary/fallback native source, no signed streaming package. All tests used separate user data, original game/saves unchanged. Initial run with debug GPU profile markers hit native Windows stack overflow before gameplay; normal title and viewport-measurement-only full route succeeded. The four valid real runs completed: initial cold and warmed route 13/13 each, fixed-camera shadow diagnostic 3/3, latest three-file quest locality retake 13/13. Glacier checkpoint was cold/unavailable, not measured. Fixture relocations between actual regions, not uninterrupted traversal. Initial admitted hut at 159.238s from startup on first run, detached build 94.571s and registration 27.669s, not release build loading time.

## Actual render-pass isolation

Same frozen camera eye/basis, 125 central frames per condition. All temporary toggles restored; no graphics-quality changes committed.

| Condition | Visible primitives | Shadow primitives | Visible draws | Median wall (ms) |
|---|---:|---:|---:|---:|
| Original | 2,535,829 | 8,936,044 | 986 | 18.427 |
| Indoor light shadows off | 2,518,927 | 6,455,628 | 984 | 18.147 |
| Sun shadows off | 2,524,678 | 2,531,815 | 987 | 18.258 |
| All three shadows off | 2,537,449 | 0 | 989 | 17.946 |
| Stump Wood 90 pine/tall-pine casters off | 2,537,665 | 7,875,170 | 987 | 19.289 |
| Occlusion off | 2,917,066 | 9,110,318 | 1508 | 19.548 |
| Occlusion restored | 2,520,295 | 9,134,240 | 984 | 18.912 |

Shadow submissions were about 77% of hut pass primitives. Sun contributes about 6.3M; all shadows disabled removes ~8.94M but changes median whole-frame time only 0.481ms on 4090. Existing inset wall occluders are effective for visible submission: 524 fewer draw calls after restoration. Do not interpret pass primitive counts as unique onscreen triangles/pixels. GPU and CPU measurement may overlap; wall time includes other native and OS work. Do not disable global shadows or lower source textures on this evidence. Lower-end devices may be more GPU-limited and require their own measurements. The previous 40-minute day cycle/10Hz visual updates are distinct from per-pass casting volume.

Initial cold wake max 3.865s wall, measured render CPU peak 3193.73ms and GPU max 23.452ms (not necessarily same exact measured frame for both maxima). Stable cold hut 32.765ms wall p50, render CPU6.763ms, GPU2.187ms, ~11.35M all-pass primitive count and ~52.35k world nodes. Warm hut 19.841ms. Warm/scene state confounds comparison across runs.

## Exact three-file quest locality A/B

Only quests.gd, rocco_bell_quest.gd, side_job_offer_art.gd content from 37f009e applied and exact blobs checked. Original backup retained, same route and viewport, separate test save; terrain cache rebuilt, so startup timing is not a controlled comparison. Stable route median wall times in ms:

| Sample | Warm base | Quest-local |
|---|---:|---:|
| Hut idle | 19.841 | 18.934 |
| Hut rear walk | 20.768 | 18.962 |
| Hut rear settled | 19.882 | 18.620 |
| West walk | 29.200 | 25.879 |
| West settled | 21.535 | 19.703 |
| Jade walk | 34.599 | 35.962 |
| Jade settled | 28.282 | 27.679 |

Most cases improved 2–11%, one worsened ~4%; GPU scene/weather/cached shader differences prevent attributing every change to quest locality. Latest wake max141.899ms vs cold3865ms not apples-to-apples. More meaningful next measurement is an exact native spawn-local streamed source comparison versus ordinary fallback with all high-quality scenery preserved, plus actual camera and geometry visibility and player safety. This file does not grant any shipping acceptance signature or declare all device hitches solved.

Normalized measured CSV tables: [baseline and diagnostics](hardware-profile-rtx4090-baseline.csv) · [quest retake](hardware-profile-rtx4090-quest.csv). Full original local logs and raw JSONL, test harnesses and screenshots archived separately to owner Library; no credentials, personal saves or unrelated files in these summaries.
