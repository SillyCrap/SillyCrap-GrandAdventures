# Developer-only live Works regional cache experiment

**Default-off, debug only, no production pack, no release.** This is a small actual native Works.build candidate using the earlier exact regional authoring pipeline. It modifies only the original terrain cover and scatter calls; ordinary construction remains the default. Base works.gd Git blob 579be8823b93e211390be2c8a759560f3be56a7d (recovered 2ce4088); if another author has edited that file, reapply just the narrow build hook and retest rather than overwrite their changes.

To enable in a debug development process, explicitly set `GAD_REGION_CACHE_PROOF=1`; regenerate each region's source-pinned packs with the current exact checkout first, in isolated user data, as in REGION_BAKE_CACHE_PROOF.md and REGION_BAKE_CACHE_EXTENSION.md. Any main/code/engine/old terrain/quality/planned input change invalidates packs. Both paths use actual live Works instance; only the exact cached Skin near/plain mesh pairs and DRESS payload substitute for their procedural generation. The source cache path is limited to user://region_bakes/{lantern,jade,bog}_proof.res and matching user://land_cell_packs directories. Missing/incompatible/cache-error data falls back to the original build. Other Works instances or reconstructed BakedLand are excluded by exact planned object identity. The original material is applied, and Skin's procedural noise seed side-effect is preserved. Live water, bridges, wayside, mist and _after callbacks remain in original order. Before supplying cached scatter, recheck native planned context and any already-produced maps against the candidate; changed data falls back to ordinary sow. Runtime has debug-only metadata flags for admitted geometry/scatter. No runtime release packaging is enabled here.

## Actual native Works.build QA

```sh
# After authoring exact current checkout packs, with isolated user data:
for region in lantern jade bog; do
  godot --headless --path . --script res://tests/region_cache_works_qa.gd -- $region
  godot --headless --path . --script res://tests/region_cache_cold_probe.gd -- $region 1
  godot --headless --path . --script res://tests/region_cache_cold_probe.gd -- $region 0
done
```

Godot 4.8-stable native, actual authored Works builds in isolation, no full world launch. Final exact parity: Lantern 259/259, Jade 211/211, Bog 182/182, total 652/652. Default path was unmarked; each enabled path admitted both caches. Exact terrain near/plain meshes, LOD ranges and collider triangles, all original DRESS mesh variants (including ordinary dynamic lawn), live grid/layers and feature/callback counts, and actual complete node-class counts match. Lantern had 207 collision shapes, 109 MeshInstances, 290 MultiMeshes, 11 lights in both paths; Jade 114/54/101/6; Bog 31/51/125/8. A deliberately changed Lantern old-piece seam was refused and the ordinary Works fallback retained native terrain/collision. These isolated tests do not certify complete room paths, multi-seat loads, actual render, or full-world admission.

Separate fresh-process cold timings, final live-map safeguard:

| Region | Ordinary Works.build | Opt-in Works.build | Reduction |
|---|---:|---:|---:|
| Lantern | 2.515 s | 1.306 s | 1.209 s |
| Jade | 2.167 s | 1.025 s | 1.142 s |
| Bog | 1.658 s | 0.856 s | 0.802 s |

~3.15 s total of this native Works slice; initial independent run before the additional map guard ~3.26 s. Live prior plan remains ~1.1–1.9 s per region and the large assembled towns/valley/cave/farm work is not included. No claim of global FPS/startup savings. Occasional isolated process cleanup warning at exit, zero QA failures. Outputs remained in isolated user data and are not committed.

## Production guardrails

This deliberately continues to use complete region cache validation, not production lazy cell paging. Source hashes are conservative (all scripts, actual lower digest, engine, planned numeric context); exact authoring tool revision must also be pinned in a future build manifest. Dynamic callback implementation identity, shared assets/textures and cross-thread ownership must be certified. Material and mesh payload duplication across pages yet needs memory profiling/content-addressed shared resource policy. Actual interactive route tests for all seats, cross-elevation paths, cave mouth, authored NPCs/hydrology, render, cold repeated full world and no regression on Android/Deck are required before enabling any production default. Keep all source fidelity and geometry. Never alter source terrain to improve timing by flattening, reducing detail, omitting collision or cutting off quests.

