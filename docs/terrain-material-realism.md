# Terrain realism and material placement

The placement atlas answers **where** a regional palette belongs. It should not draw
the snowline, cliffs, or banks. `scripts/visual/terrain_placement_map.gd` generates a
single continuous world-space RGBA8 texture with mips: RGB weights are alpine,
wetland and ash; the remaining weight is temperate. Alpha is the rollout footprint.
`scripts/terrain.gd` uses that one lookup, then decides how the surface behaves.

## Reference and decisions

- [Ubisoft's Far Cry 5 procedural world generation](https://www.gdcvault.com/play/1025215/Procedural-World-Generation-of-Far):
  keep hand-authored regions and traversal as the baseline; share the procedural
  language for biome, rock and water placement underneath.
- [SideFX's erosion workflow](https://www.sidefx.com/docs/houdini/heightfields/erosion.html):
  distinguish water-carved channels, deposited sediment, debris and flow.
  The current release is an art-directed surface approximation, **not** an erosion
  simulation. For the next geometry pass, bake sheltered pockets, runoff routes and
  talus from the authored height/mesh offline. Lock roads, shorelines, entrances,
  crossings and build pads. Color/noise alone cannot fix a flat silhouette.
- [Godot image importing](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html):
  mipmaps for 3D; profile appropriate VRAM compression for future painted color
  and normal maps. Keep region weights in linear data, not color. Treat distant
  parallax art (ART-06) separately from the near-terrain texture budget.

## Second rollout

- Alpine switchback: real face angle now governs where snow can settle. Wind
  shelter and the existing broad rock fields break the boundary along ledges.
  Exposed shoulders and cuts vary within the same palette.
- Honey Bog: the floor-height/shoulder mix drives darker wet peat beside the
  authored dry trail; the logged dry route, cliffs and the honey surface stay
  intact. Moisture here is a local heuristic, not a simulated water table.
- Cloud Dock: activate the blend only on its local snowy shelf. Leave the green
  Glacier Tarn, Lantern Town and Mount Gloom out. The headwall mesh and distant
  ridges do not use this rollout as replacements.
- No new texture fetches, geometry, collision or physics. The current atlas is
  160×352; the desktop Compatibility checks are not Android frame-time or memory
  measurements.

## Acceptance for the next extension

1. Run `godot --headless --script tests/terrain_placement_map_qa.gd` and the
   imported-world `tests/terrain_placement_rollout_qa.gd` traversal regression.
2. Compare the same lighting and camera on the trail, obliquely across a slope,
   and from a vista. Keep real rock breaks, avoid a snow stripe or disconnected
   shiny patches, and check the next region still looks like itself.
3. Lock the camera and swap the atlas for a placement A/B; the shared material's
   `biome_surface_detail` switch isolates surface behavior when using the same
   atlas. Preserve fog and the authored route in captures. Keep separate 
   reference and gameplay shots, with honest grading rather than a 10/10 claim.
4. Place true erosion cuts and talus geometry first where already-planned rock
   passes need silhouettes. Let normal/roughness maps fill only small detail.
   Extend one region at a time with path checks and matched footage; check
   actual Android motion, frame time and memory before whole-map rollout.

## Distant vistas (ART-06)

Use high-detail images only at distances where scenery stays out of gameplay.
Start with two or three world-anchored depth layers on Cloud Dock's ravine so
near ridges shift faster than far peaks, and let distance haze soften contrast.
Keep a geometry fallback behind the shot for wide ferry turns: a single
front-facing picture is not a full 3D mountain. If turns reveal cards edge-on or
the silhouette jumps, use a few matched-angle renders from an approved source
rather than more stacked alpha. [Epic's impostor baker](https://dev.epicgames.com/documentation/en-us/unreal-engine/impostor-baker-plugin-in-unreal-engine)
illustrates the angle-blending approach; [Godot's visibility ranges](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html)
provide the distance-based handoff. Compare the same ferry route at both
graphics tiers and measure texture residency and transparent overdraw before
retiring distant geometry. No new parallax art ships in this terrain rollout.

## Procedural slate normal prototype

`scripts/visual/procedural_rock_normal.gd` builds a wrapped height field from
offset bedding, branching fractures and fine chips, then encodes the gradient
as a +Y tangent-space normal map. It is deterministic and entirely local to the
game code. It is an offline bake, **not** enabled in the live terrain material.

From a Godot source checkout:

```sh
ROCK_NORMAL_OUT="$PWD/weathered_slate_normal.png" godot --headless --script tests/procedural_rock_normal_qa.gd
```

The optional PNG is a linear RGB normal texture. Enable **Normal Map** and
**Mipmaps** on import, and compare close and wide views with the same light
before replacing any existing asset. To audition it without rewriting the
shader, swap the `rock_normal` texture on `Terrain.land_material()` during a
capture, leaving the snow normal and height/material placement unchanged.
Do not generate this texture per chunk or per frame. The QA checks seamless
height boundaries, normal vector length, non-flat coverage and reproducibility.

### Chiseled variant and reusable asset intake

The original slate treatment reads too softly. The opt-in variant uses
staggered beveled joints between beds and bakes matching stone color from the
same cavities instead of overlaying new creases on a differently painted rock.
Test both profiles; do not replace the live global terrain texture with either
candidate yet. In the bare-rock comparison the sharper variant still repeats
too visibly for a large hero cliff.

```sh
ROCK_NORMAL_PROFILE=chiseled \
ROCK_NORMAL_OUT="$PWD/chiseled_slate_normal.png" \
ROCK_ALBEDO_OUT="$PWD/chiseled_slate_color.png" \
godot --headless --script tests/procedural_rock_normal_qa.gd
```

For a photo-based or sourced replacement, record asset name, original provider,
license, projection, normal convention and import settings alongside the files.
Keep the complete matching map set (not just a normal) under one reusable
material; render a matched angle on an exposed cliff before wider rollout.
Keep private share links out of repository docs; record a stable approved source
other project agents can access. The owner's UnrealServer share did not expose
its listing at the first check. Nothing was downloaded, imported or cleared to
redistribute from it.

Screening: the existing project Drive archive
`Meshy_AI_Cliff_and_Gorge_Town_20261216_texture.zip` has one OBJ (638,954
vertices and 1,278,664 face records), its MTL, and a single 8192² diffuse PNG;
no separate normal or roughness map. Use as shape/reference or selectively
rebake after reduction, not as a reusable terrain material or a mobile import.
The archive was inspected but not added to the repository. A public comparison
candidate if the UnrealServer share stays inaccessible is
[Poly Haven Rock Face](https://polyhaven.com/a/rock_face) (matching diffuse,
OpenGL normal, roughness and displacement; see [CC0 license](https://polyhaven.com/license)).
Audition a small version on an exposed alpine cliff before replacing anything.

### Cliff and Gorge Town stone-color extraction

The archive does contain useful mineral color in one lower-left stone UV island.
The rest of the atlas interleaves wood, roofs and separate meshes and must not
be sampled as a terrain tile. With the original project archive and Pillow:

```sh
python tools/bake_cliff_atlas_patch.py \
  Meshy_AI_Cliff_and_Gorge_Town_20261216_texture.zip cliff_town_stone_color.png
```

This reads only the expected PNG, crops stone clear of the timber border and
feathers both axes to produce one 512² sRGB color tile. No source atlas or OBJ
is needed at runtime. Import as repeating color with mipmaps. Treat this as
warm weathered blockwork: good to audition for retaining walls and dock
footings, not a universal mountain material. The source contains no matching
normal or roughness; keep those independent or author them for the patch, and
don't infer rock depth from its dark painted joins. Store the licensed source
archive in the project's shared asset store; do not commit the original atlas.
This remains a study rather than a live surface change.

To reproduce the cooler Cloud Dock study without changing the warm default:

```sh
python tools/bake_cliff_atlas_patch.py \
  Meshy_AI_Cliff_and_Gorge_Town_20261216_texture.zip cloud_dock_stone.png \
  --profile cloud-dock
```

This optional palette mutes the moss and beige, retains darker joints, and
shifts the light faces toward cool granite. The warm option remains
byte-identical to the first bake. Use it as an sRGB albedo only, with mipmaps.
For the East Freight footing study, audition the existing stone batch and
keep its snow/fog, deck wood, iron, rock anchors, collision, and surrounding
terrain unchanged. The trial left the live material unchanged until the Cloud Dock rollout below.

### Per-scene atlas profiles

The same crop now bakes three explicit presets, each with a separate normal
strength: `warm` for dry masonry, `cloud-dock` for cold and more defined footing
edges, and `jade-valley` for darker stone with quieter relief. Example:

```sh
python tools/bake_cliff_atlas_patch.py \
  Meshy_AI_Cliff_and_Gorge_Town_20261216_texture.zip jade_stone_color.png \
  --profile jade-valley --normal-out jade_stone_normal_gl.png
```

The optional OpenGL (+Y) normal filters out broad baked light and suppresses
pixel-grain before taking periodic gradients. It is a color-derived relief
approximation, not measured depth. Import color as sRGB, normal as linear,
and enable mipmaps and repeating for both. `scripts/visual/atlas_stone_material.gd`
returns a local duplicate of the existing snowy shader, keeping its snow and
lighting, with per-scene scale/roughness. It does not mutate a global material.
The Cloud Dock variant was checked on the isolated, authored East Freight
footing mesh in Godot Compatibility. The complete live scene render did not
finish for that trial; the later scoped rollout is recorded below.

The 1K Poly Haven Rock Face set was downloaded and tested in a matched Godot
wall-material study. The official [file manifest](https://api.polyhaven.com/files/rock_face)
lists `Diffuse/1k/jpg`, `nor_gl/1k/png`, and `Rough/1k/jpg`; all three decoded
at 1024² and matched the documented download digests. The photo-based surface
reads more like a continuous natural rock face; the atlas profile reads as
masonry with visible joints. The scan is warm/russet, so start on a dry exposed
cliff, or cool its albedo independently for an alpine test. Keep the matching
normal and roughness together. That study did not commit map binaries or change the live scene; see the scoped rollout below.

## Live Cloud Dock stone rollout

The fractured headwall uses a cooled, downsized Rock Face material while the
existing snow, rock geometry, and deeper procedural joints remain. The East
Freight trestle uses the cool atlas profile on just the stone seats. Deck boards,
metalwork, collisions, other docks, and distant ridge art are unchanged. Keep
these two approaches distinct when extending to other areas.

Four 512² mipmapped WebP maps total about 922 KiB in source. Headwall roughness
shares the B channel of its linear RG-normal texture; do not import that map
as a standard normal texture or upload the original atlas. See
[Cloud Dock material sources](../assets/textures/cloud_dock_stone/SOURCES.md).
`tests/east_quay_qa.gd` checks the four maps have mipmaps and only one East
Freight batch surface uses the finish. Both characters passed the walk out
and back and the East Quay clearance test in the desktop Compatibility fixture.
On-device Android performance has not been measured.

## World terrain natural-rock rollout

The approved Cloud Dock Rock Face color and packed relief maps also serve the
shared exterior land material. No new texture files or material/draw batches
are required. Temperate ledges use a warmer mineral tint, Honey Bog rock is
darker and less sharp, alpine rock is cooler, and Mount Gloom keeps the existing
ash/ember palette with restrained scan variation on exposed slopes. The
regional blend follows existing biome weights, with terrain-mark fallback
outside the atlas bounds. This does not widen the separate snow/placement
pilot or repaint dry trails, deep snow, authored landmark materials, bridges,
mud, grass, water, interiors, or the volcanic tower. Custom masonry and distant
parallax art retain their separate workflows and existing appearance.

Rock scans fade out over broad pixels at long distance. Two wall projections
are sampled on eligible rock; their packed normal and roughness are sampled only
when close. No geometry, heights, collision, map pins, or routes change.
`tests/regional_rock_material_qa.gd` checks all four palette bindings, excludes
the generic non-land material, and runs the Bog walk and alpine floor probes.
Compatibility material comparisons use actual isolated terrain slices so they
do not require the full map's render memory. These are not Android frame-time
measurements or full-location art grades.

### Regional bedding and relief follow-up

The exterior rock shader breaks long procedural joints into staggered segments.
The two existing wall projections lean in opposing directions and the packed
normal slopes follow those same axes. Alpine and temperate exposed rock retain
more close-up detail, with gentler relief in Honey Bog and Mount Gloom. This is
a shading pass, not erosion of the terrain mesh. It adds no textures, texture
fetches, draw batches, or collision changes.

Matched Godot Compatibility renders compare actual isolated terrain for Honey
Bog, Jade Valley, the alpine switchback, and Mount Gloom. The visible change is
strongest on the exposed Bog and Jade walls. The 4-palette / 2-mipmapped-map
regression, Stiffles's Bog round trip, and the alpine floor probes passed in the
desktop fixture. Android hardware and full-scene performance remain unverified.

## Cloud Dock desktop image layers

Three independent 1536×1024 mipmapped WebP cutouts reuse the current
in-engine Cloud Dock silhouettes. They are newly baked from those meshes
using the approved CC0 Rock Face color; the earlier private pilot images
are not included. Near and far cards are anchored separately in the world.
A per-camera gate fades into the existing 3D meshes when the camera pulls
away or rises; nothing listens to player one's camera globally. Android
and iOS retain the old meshes without loading the card textures.

For a new bake, run `tools/bake_cloud_dock_parallax.gd` in Godot with a
1536×1024 window, Compatibility renderer, and an existing destination in
`SHOT_DIR`; save its three transparent renders as appropriately compressed
WebP cutouts in `assets/scenery/cloud_dock_parallax` (keep alpha and mipmaps).
The bake script disables the cards during capture. Do not substitute the
private pilot art. Keep the 3D fallback.

Local `tests/cloud_dock_parallax_qa.gd` verifies the cameras' independent
material gate, three distinct depth layers, fallback meshes, 13,595
clearance samples, and both heroes' East Quay round trips. Standalone Godot
captures checked the matched camera and a shifted view; this is not a
native Windows gameplay or ferry-cinematic test. The Windows preview
reuses the previous Windows export's imported assets and runtime, with
current runtime scripts and the new imported textures. It is not a clean
platform reimport and no Android package was produced.
