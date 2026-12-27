# Actual Windows moving-stream comparison (Dec 26)
Owner's isolated 3970X (32C/64T), RTX4090 24GB, Windows native Godot4.8, Forward+ Vulkan. Window1920×1080, player viewport1914×1074, 100% native scale, desktop materials, standard textures and mesh LOD, high shadows and bloom, AA/SSR/AO/SSIL off, no FSR; exact same graphics profile throughout, not maximum. Source-only actual admission, not published package. Exact staged source scopes:
- a11 + official Win64 native digest admission: physical scheduler baseline.
- 1c11cc56 exact four scheduler sources; combined bee49af adds four lazy-snow sources; actual combined native residents High120/343 (vs170), initial scene 43,444 instead of46,135 nodes and 15,781 versus16,663 physics shapes.
- 542684ab exact scatter rank source only added to isolated Windows combined profile; not all later game/story scripts. Actual route and ten-second dwell each; same native 13/13 route assertions, exit0. One engine mesh_get_surface_count null message during detached High mountain build before profiling activation, no stack identifying origin; do not claim clean build or cause.
  
| phase, wall time ms | old p50/p95 | scheduler p50/p95 | + lazy snow | + moving rank |
| --- | --- | --- | --- | --- |
| hut long dwell | 22.583/55.937 | 18.542/23.827 | 18.428/23.853 | 18.617/23.946 |
| West long dwell | 105.559/133.276 | 25.691/38.334 | 21.762/36.697 | 20.356/32.081 |
| Jade long dwell | 32.398/114.645 | 20.219/31.905 | 21.400/32.185 | 20.789/31.082 |
| West walk p50 | 156.602 | 70.090 | 49.194 | 38.878 |
| Jade walk p50 | 175.047 | 68.541 | 79.841 | 56.284 |

Moving rank reduced actual West settled rank medians 11.210→2.220ms, West moving 20.565→12.893 and Jade moving13.903→9.516. Remaining real native collision publication spikes: after admitted actor 21 native publishes, 19 optional (12 scatter dependencies118.518ms; 7 proximity77.053ms) and only2 mandatory exact10.244ms. Optional 195.571/205.815 (95% of measured call time). Worst optional22.399ms (17,883 near and392 plain tris), next19.864ms on only3,126 near and58 plain, hence triangle count alone does not predict stalls. NPC visual_stream.tick nested actual Jade movement 75.098ms/11 frames, max41.972ms; separate fix in progress.
  
The native terrain-cook investigation rejected worker prewarm and shape partition; keep exact native physics. See [reproducible investigation and source](benchmarks/terrain-cook/INVESTIGATION.md). Prioritize required true swept-route/destination support and measure whether optional terrain publication in slack improves movement rather than simply moving cost or causing route guard stalls. No geometry/quality downgrade and no claim of release-ready or Android test. Raw comparative CSVs: [scheduler+lazy](benchmarks/windows-rtx4090-combined-before-after.csv), [moving rank](benchmarks/windows-rtx4090-cold-rank-before-after.csv), [exact optional publication classification](benchmarks/windows-rtx4090-terrain-publication-classification.csv).
