# Replacing the old world textures

Keep each replacement scoped to the existing geometry and its purpose. A
rough natural trail is not built flagstone, and exposed cliff rock is not
foundation masonry. Replace the old color/normal/roughness in the chosen
footprint instead of tinting the old diffuse globally. Preserve trail
visibility, snow behavior, material tiers, paths, lighting cues, and physics.

## What is still feeding the game

| Surface | Current source and what that means | Next proof |
|---|---|---|
| Natural and built high-mountain treads | [Terrain](../scripts/terrain.gd) calls [Mats.stone_texture](../scripts/mats.gd) and blends that stock stone onto both worn outdoor centerlines and constructed areas. Frostbite’s east natural approach is the first exception, below. | Check one packed trail in a different biome; explicitly keep surveyed masonry, stairs and courtyard pavers. |
| Snow and exposed rock | The same terrain material still loads original [painted rock/snow color and normals](../assets/textures/painted), as well as Cloud Dock’s newer scanned-rock maps and the per-biome placement lookup. The result is mixed, not a full replacement. | Compare a single wind-packed snowfield, a soft drift and a rock exposure at two camera distances. Use the CC0 [snow kit](../assets/shared/world_detail/README.md) where it suits the concept, leaving reactive prints intact. |
| Timber, roof tiles and wall finish | [Mats](../scripts/mats.gd) still selects painted planks/timber and retains procedural barrel tiles and 128px fallback materials. Some authored building models also have their own material finishes, so deleting or blindly swapping the fallback would miss those. | Audit one representative walk-in house with its actual authored assets. Test roof, grain, joinery and plaster separately; preserve the Chinese mountain silhouettes and walk-in layout. |
| Authored props and models | Imported GLBs can use local texture atlases rather than the terrain library. Prior rig repair preserved those atlases intentionally. | Track the asset and actual material slot per prop. Replace maps that look flat or stretched in normal gameplay view, not all textures in the model indiscriminately. |

## First replacement: 33 m of the Frostbite east approach

[The Frostbite tread footprint](../shaders/frostbite_stony_tread.gdshaderinc)
is a feathered strip along the existing approach centerline, short of the
Monastery court. Within it, the previously painted slabs give way to
[Poly Haven Stony Dirt Path](https://polyhaven.com/a/stony_dirt_path) color,
OpenGL normal and roughness from the already shipped CC0 kit. A rotated
second sample and irregular snow patches help break visible repetition.
The low setting uses one albedo sample and skips the new normal and
roughness reads. No extra colliders, geometry, textured overlays, or
downloaded duplicate assets were added. Neighboring terrain and designed
pavers keep their original materials.

Compare the same camera against the original Frostbite terrain in Godot
Compatibility; the controlled capture excludes the rest of the scene.
Separately run `tests/frostbite_stony_tread_qa.gd` through the normal game
entry for real trail traversal and five local seats. Full device frame time
and wider texture replacement remain open.

## Ice Canyon crossing: the two survey lodges and bell tower

The two walk-in survey rooms no longer use flat swatches. Existing planks
and tighter-grained timber distinguish the floorboards from the dark
frames. Lime walls use the scanned mineral grain at a smaller scale, with
storm-weathered tile and dressed-stone footings outside. Russet and teal
hangings use the project's wool color, normal, and roughness maps. The
tower now uses the same scanned lime, wool on the awning, textured rope,
and photographed powder for its snow caps. The survey-room lights stay
warm amber. The existing normal maps use stronger local relief on wood,
roof tile, and lime; wool and powder also have their normal maps enabled. No geometry, collision, routes, or snow-stamp behavior changed.

- [Texture bank sources](../assets/shared/world_detail/README.md) and
  [Cloud Dock mineral maps](../assets/textures/cloud_dock_stone/SOURCES.md).
- `tests/public_chasm_landmark_qa.gd -- --materials-only` checks the
  installed finishes, floor support, bridge and flight clearance, and
  guards in the live world. The older automated straight-line walk now
  encounters the solid survey checkpoint bowl; this material pass does
  not move that checkpoint or change traversal geometry.
- `tests/chasm_texture_views.gd` renders the actual buildings and the
  existing bridge from fixed views on neutral ground, without the full world or
  time-of-day effects. It also renders the same lodge with the normal maps off
  for a lighting-only check.
