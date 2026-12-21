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
- Hearthgate-District.webp: 2156×981.
- Farfold-District.webp: 2044×891.

These alternate district art files use the same offline bake, adding the
original pagoda mesh, individual tiled dwellings and packed-snow terraces.
Pass `villages` after the output directory to regenerate this pair. No old
map towns, interiors, terrain routes or physical structures are deleted.
