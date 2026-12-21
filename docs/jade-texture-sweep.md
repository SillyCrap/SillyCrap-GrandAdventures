# Jade Valley: first texture coverage pass

- **Water Gate and waterfront:** Water Gate bridge tread keeps the flagstone layout
  with fine grit; the cut arch, coping, dry bank rocks and wet channel get separate
  rocky finishes. The wet finish follows the actual river grade rather than making
  all of the dry bank glossy. Quay timber and the paired pavilion roofs use the
  existing weathered town finishes.
- **Market and retaining walls:** Use the cliff-kit stone and matching relief on
  the existing courses and foundations. Irregular pavers keep their melt and
  snow fade, with stone grain and gravel filling the formerly flat areas.
- **Jadeite Mine:** The existing exterior supports and siding use weathered
  timber. The entrance shaft and mine hall's old flat roadbed now use the
  shared gravel color, normal and roughness maps.

This is a material pass. Bridge, rail/collision, paths, water flow, snow and
ore lighting retain their existing rules. No new texture downloads or meshes.

Sources already in the project: [stone](../assets/textures/cloud_dock_stone/SOURCES.md),
[world detail](../assets/shared/world_detail/README.md).

- Material and shape check: `godot --headless --script res://tests/jade_texture_sweep_qa.gd`.
- Fixed route views: `godot --rendering-method gl_compatibility --script res://tests/jade_texture_sweep_views.gd -- /absolute/output`.
  The fixture uses the live builders and cropped local terrain samples;
  it is not a screenshot of a complete running campaign.
