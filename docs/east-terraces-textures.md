# East Terraces: material coverage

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
