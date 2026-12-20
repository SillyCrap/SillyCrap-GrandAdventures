# Spires photographic skyline

The two 1536 × 1024 transparent WebP layers are photographs with their sky
masked, not renders of new mountains or copies of game reference images.

| Asset | Original | Credit and license |
|---|---|---|
| `NearRidgePhoto.webp` | [Snowy mountain in the Dolomites](https://commons.wikimedia.org/wiki/File:Snowy_mountain_in_the_Dolomites_(Unsplash).jpg) | Mack Wanders, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `FarRidgePhoto.webp` | [Thunderbird Mountain](https://commons.wikimedia.org/wiki/File:Thunderbird_Mountain.jpg) | U.S. National Park Service, U.S. public domain |

For another import from the same sources, use the original JPEG without
reframing. Export the matching `tools/spires_photo_masks/{near,far}-mask.svg`
at 1536 × 1024, soften the mask by 0.8 px, resize the JPEG to the same size
and copy the mask into its alpha channel. Export straight alpha WebP
(quality 83) with no photo metadata. Leave mipmaps and alpha border fix on.
Use a fresh trace if substituting another photo; never bake a strip of sky in.

`scripts/spires_parallax.gd` places the two planes at different distances,
blends the bases into a local cloud bank, and gates them per camera. Existing
3D terrain, gameplay fog, and collision remain. Android/iOS do not load
either plane. The retired procedural layer images remain in Git history;
`tools/bake_spires_parallax.gd` is the archival Godot bake workflow.
