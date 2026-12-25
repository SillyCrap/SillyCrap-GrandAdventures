# Exact Farm Terraces and fixed Cloud Dock neighbor cache extension

**Scoped developer-only proof; no default activation or binary packs committed.** This extends the prior exact region cache's supported owners from Lantern/Jade/Bog to Farm and Dock. Test source game scripts are the same pinned 53c2eece, Godot 4.8 stable 6b1d9928d, actual Lower source with SHA-256 082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151. Authoring tool source base 105826223c2774a4b27f49691079a74a7fc5fff2. The existing default-off runtime adapter already iterates the exact named plan-owner registry; nothing else changes in the game scripts.

## Real upstream dependency

Farm's authored _meets consults Lantern's already planned terrain seam; Dock's _edge consults Farm's authored terrain seam. Tool initializes live preceding Lantern→Farm→Dock in the same dependency order as Terrain.SET_IN, with exact lower old callback on each. It refuses any preexisting unknown dependency plan before capture. Actual final grid and all source/context digests remain exact. The physical farm fields/flume, water, bridges, roadways, dwellings, dock boardwalks and ferries are still built using their normal live plans and feature constructors, not reconstructed or frozen. The floating Cloud Island Harbor is separate from fixed Cloud Dock and is not cached by this extension. No route/navigation/terrain redesign.

Native payload and actual scoped Works tests, sequential separate region processes:

| Region | Exact payload checks | Actual Works checks | Near/plain pairs | Exact near collision triangles | Scatter instances | Variant mesh count |
|---|---:|---:|---:|---:|---:|---:|
| FarmTerraces | 296/296 | 274/274 | 20 | 110,083 | 276 | 132 |
| DockLand | 225/225 | 215/215 | 18 | 254,547 | 57 | 93 |

**1,010/1,010** checks; exact raw vertex/index/normal/custom data buffers, near/plain collision, visibility ranges, scatter transform/custom data and normal DRESS lookup identities. Full *regional Works.build* native node counts exactly match (Farm 192 CollisionShapes, 126 MeshInstances, 246 MultiMeshes; Dock 28,47,64). Changed old-piece seam, wrong source, changed quality, changed planned height, unknown preplanned neighbor, and actual upstream live grid perturbed +0.25m despite identical lower source SHA all rejected. Payload read leaves upstream live plan unchanged. Actual native authoring source hashes (scratch only): farm b9f461e885b9aa8c0388ee48d1c97750ce97fc50e52d9c2add259fe30c2a5a63; dock c73583214c9ef73046e1549cdb2cc9808dc60d31d771d1db19cd0d02af3d2972.

Representative independent cold-process Works-build timing: Farm 1.897s ordinary → 1.127s cache (~0.770s), Dock 2.459s → 0.918s (~1.541s), combined ~2.31s of this slice, not full regional arrival or startup. Live dependency-chain planning remains ~2.0–2.6s for Farm (includes Lantern plan), ~8.9s for Dock (includes Lantern + Farm plans). Raw resource read vs procedural generation: Farm .258s vs .992s; Dock .235s vs 1.573s. Actual full assembled Main expanded five-region integration is **not run yet**; prior three-region full A/B stands separately.

## Reproduce (isolated user data)

```sh
for region in farm dock; do
  godot --headless --path . --script res://tools/land/pack_region.gd -- region=$region lower_sha=082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151 source=user://region_bakes/${region}_proof.res out=user://land_cell_packs/${region}_proof
  godot --headless --path . --script res://tests/region_cache_neighbor_qa.gd -- $region
  godot --headless --path . --script res://tests/region_cache_neighbor_works_qa.gd -- $region
  godot --headless --path . --script res://tests/region_cache_cold_probe.gd -- $region 1
  godot --headless --path . --script res://tests/region_cache_cold_probe.gd -- $region 0
done
```

Future expanded full harness requires all five packs in equal fresh XDG A/B, opts in only with debug and GAD_REGION_CACHE_PROOF=1; add --expanded-regions to full Main QA. Default remains unchanged and missing or mismatched candidates always use original Works. No production pack or full visual/physical-route/device memory certification.

## Remaining ownership

Hidden StumpWood is a separate authored plan with ground overlap callbacks connected to actual Terrain and a deliberate open-cell cut. Do not reuse lower-only author callback for it. Honey cave's sculpted actual rock/comb/honey near/far + solid .res resources already exist; dynamic fluids/sneeze/foliage/light are separate. Lower/high/valley city authored binary meshes already exist, with independent streaming work. Buildings, interiors, quests, moving harbors, actors, water and procedural decorations not covered by exact cached Works payload still need separate ownership/lifetime and staging designs. Never equate terrain prebake with all world buildings or all gameplay systems.

