# East Terraces: material coverage

> **History.** The place this describes was rebuilt on Dec 24: see [the farm terraces](farm-terraces.md). The files and tests named below are in git history (before `419e04a6`).

- Stair treads and low cheeks read as quarried stone blocks instead of
  oversized road cobbles. The four upper flights still use their original
  swept center, snow compaction atlas, and continuous slope collider.
- The five banks use the existing scanned powder on their original snow
  sheets, with a damp edge next to the joined meltwater channels. Snow
  displacement, stamp data, and water cutouts are unchanged.
- The ledge rock uses the shared scanned slate and packed relief. The old
  rock boxes retain the same shader displacement; the existing shaped
  crags get color and normals only, with no geometry or collision changes.
- The active spillway bed uses wet stone and grit instead of procedural
  pebble silhouettes alone. It retains its current animated caustics and
  transparent water. The five garden beds keep their shapes and plant rows,
  with photographed fine grit in the loam.

Sources: [world detail kit](../assets/shared/world_detail/README.md) and
[Cloud Dock stone](../assets/textures/cloud_dock_stone/SOURCES.md).

Checks: `godot --headless --script res://tests/east_terrace_texture_qa.gd`.
For fixed cameras, run `godot --rendering-method gl_compatibility --script
res://tests/east_terrace_texture_views.gd -- /absolute/output/directory`.
That fixture uses the shipped Terrace builders with a cropped terrain sample;
it does not load the separate upper ridge beyond the bridge.

## East Terraces water follow-up

The four catchpools and five feeder spillways now use the river's visual approach:
a quieter shallow shelf, animated surface normals and broken crest foam. Pools
add expanding ripples and foam centered on the real waterfall receiver. The
four cascades plus the lower drain outlet share the softer, fragmented curtain
finish; the outlet uses reduced spray shading. This is a rendering change, not
a simulated flood or a new water collision surface.

The horizontal sheets respect the existing Fluid Refraction setting. No screen
texture is sampled with it Off, and the curtains remain screen-free either way.
The original connected lip/receiver positions, drainage, impact emitters and
scanned stone bed are retained. Verify production material bindings with
`tests/east_terrace_water_qa.gd`.

## Exposed ledge strips

The original five snow-slab rims no longer render as uninterrupted pale
bands. Scanned exposed stone runs underneath uneven thin snow; the
water-facing center changes to damp mineral rock where the falls pass.
Only the rim mesh's material changes: the snow stamp sheets, the exact
slab collisions, and the cascades are not touched. The material check in
`tests/east_terrace_texture_qa.gd` verifies all five rim assignments.
