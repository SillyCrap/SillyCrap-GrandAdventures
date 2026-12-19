# Mountain and rock overhaul: reference-first workflow

Scope: all mountain ranges, canyon walls, standalone rocks and cave/shaft approaches. Keep the game's stylized Chinese mountain setting. The earlier round-peak and horizontal-bed look is not the art target.

## What to borrow from real terrain

- [Huangshan UNESCO Global Geopark](https://www.unesco.org/en/iggp/huangshan-unesco-global-geopark): one granite massif can contain rounded crests, upright columns, exposed ledges, and valleys that radiate out from their shared roots. Different fracture sets produce different faces. Use Huangshan for the temperate granite and cloud country, not as a mandate to copy the real site or to put horizontal layers on every cliff.
- [Huang, Diffendal & Yang: structural evolution of Huangshan](https://digitalcommons.unl.edu/natrespapers/120/): three principal joint directions and faults. Give each group of cliffs two or three coherent fracture directions; don't give every rock the same stripes. There is disagreement over local glaciation, so use [USGS Glacier National Park](https://www.usgs.gov/geology-and-ecology-of-national-parks/geology-glacier-national-park) separately for the colder biome's cirques and U-shaped valleys.
- [SideFX: realistic heightfield workflow](https://www.sidefx.com/docs/houdini/model/terrain_workflow.html) and [Project Pegasus landscape case study](https://www.sidefx.com/tutorials/project-pegasus-landscape-creation/): block out the landforms at low resolution, seed obstacles and varied rock hardness, split the mass with erosion, refine the shape, then add materials and scatter.

## Build and review in this order

1. **Reference and silhouette.** Use the existing Cloud Dock, Bee Cave and Bear Peak art as targets. Start with plain gray geometry at a matching gameplay camera and a wider valley view. Trace the ridgeline, shared roots, main saddle, drainage outlets and the empty space between peaks. If the gray view looks like cones, walls, or a row of identical pillars, reject it before adding materials.
2. **Erode actual ground.** Route water down the form. Carve fewer large catchments with tributaries that join a lower valley; leave benches in harder rock. Let debris accumulate at the foot rather than hanging midway. Paint non-eroding buffers around trails, bridge landings, caves, dock approaches, and prepared settlement pads. Keep visible terrain, foot support and shoreline guides aligned. Use dedicated cliff meshes only for ledges/overhangs the heightfield cannot express and seat them into real ground.
3. **Finish by geology, not a global filter.** Use the same slope/shelter/drainage masks to put snow on ledges and in sheltered gullies, darker damp rock in channels, and loose debris downslope. Keep fresh cuts in mines distinct from old weathered faces. Standalone boulders share their area's geology but keep distinct silhouettes, snow caps, and support.
4. **Verify before rollout.** Matching before/after with ordinary weather and characters, at player height and from a distance. Walk authored routes and both bridge approaches without jumping. Check game camera sightlines, local split-screen, desktop Compatibility and actual hardware where available. Bake terrain and reuse the existing chunks; nearer geometry/LOD rather than a runtime erosion system. GPU frame time and memory are separate tests, not conclusions from a screenshot. See [Godot 3D performance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html).

Next art proof: one concept-matched cliff segment at Cloud Dock, with uneven jointed faces and walkable terraces. Do not spread a candidate to all mountains until this plain-shape and snow-material review works. A published terrain layer such as [Copernicus DEM GLO-30](https://registry.opendata.aws/copernicus-dem/) can provide a real silhouette reference when available; it is not a drop-in replacement for authored level routes.

## Current candidate notes

- `dot/rock-erosion-world-pass` is review only. The user did not approve either the subtle Summit Camp rock trial or the rounded Eastern Range shape. Do not fast-forward main to those drafts.
- The wide-gorge experiment blocked the actual Stiffles walk across the longest Spires span even though all floor rays hit. Restoring the original crossing grade, while retaining the scenic ridge outside it, passed all 158 deck probes, four endpoints, and the 546-tick walk. Preserve that crossing grade in future silhouette work.
- No APK, no main gameplay change.
