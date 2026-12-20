# Cloud Dock photographic horizon

| Layer | Source | Credit and license |
|---|---|---|
| NearRavinePhoto.webp | [Sunny Canadian mountain ridge](https://commons.wikimedia.org/wiki/File:Sunny_Canadian_mountain_ridge_(Unsplash).jpg) | Andy Fitzsimon, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| FarWestPhoto.webp | [Mt. Rainier](https://commons.wikimedia.org/wiki/File:Mt._Rainier_(64249e8299544d18a9f8b87e2a3a4ce7).jpg) | U.S. National Park Service; public domain in the United States |
| FarEastPhoto.webp | [Snow mountain](https://commons.wikimedia.org/wiki/File:Snow_mountain_unsplash.jpg) | Marcelo Quinan, CC0 1.0 |

These are independent public photographs, not game reference art or previous
screenshots. Crop the photos to the SVG viewboxes in
`tools/cloud_dock_photo_masks/` (coordinates expressed in each source
downscaled to width 720), resize crop and trace to 1536 × 1024, soften
the mask by 0.9 pixels, set it as straight alpha and export WebP quality 82
without camera metadata. Do not bake clouds or original sky above the
traced skyline. Mips and alpha-border fix stay enabled.

The previous mesh-bake workflow is unchanged. On desktop the three new
cutouts use the existing docks' camera positions and depth / 3D fade.
A low cloud bank covers the lower crop in the same shader pass. This does
not change the existing ferry, main terrain, weather, or geometry fallback.
Mobile still uses only the original 3D fallback.
