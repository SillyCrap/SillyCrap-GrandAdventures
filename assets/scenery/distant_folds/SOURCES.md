# Eastern Fold scenery
- Frostfold-Hamlet.webp: 2031×764, original in-engine bake of the authored
  market-house geometry and licensed in-repo building and stone materials.
- Honeyweed-Terraces.webp: 1987×864, original in-engine bake of the authored
  granary, terraced soil, stone and stylized fictional honeyweed. These are
  noninteractive pixels; they do not add harvestables or geography to the map.

Rebuild with Godot at 2560×1440:
`godot --path . --rendering-method gl_compatibility --resolution 2560x1440 -s tools/bake_eastern_folds.gd -- /absolute/output/directory`.
Keep transparent outlines and enabled mipmaps. Do not export the staging
geometry as a gameplay stone shelf.
