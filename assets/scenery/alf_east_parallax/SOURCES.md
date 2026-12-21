# Alf’s eastern photo ranges

| Layer | Photo | License |
|---|---|---|
| NearTeton.webp | [Grand Teton in Winter](https://commons.wikimedia.org/wiki/File:Grand_Teton_in_Winter-NPS.jpg), National Park Service | United States public domain |
| FarIsolation.webp | [Snow and sunset at Isolation Lake](https://commons.wikimedia.org/wiki/File:Snow_and_sunset_at_Isolation_Lake_(Unsplash).jpg), Sergei Akulich | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |

The mask SVG viewboxes in `tools/alf_photo_masks/` use coordinates from
each original scaled to 640px wide. Crop the corresponding original JPEG
at that proportional rectangle, resample to 1536 × 1024, use the SVG as
a straight alpha mask softened by 0.85 px, and save quality 83 WebP.
Near saturation 83%; far brightness/saturation 83%/56%. No original
sky, terrain collisions, nor private reference art are included.

Low clouds and per-depth rock fade hide the source photographs' lower
foregrounds. The real valley, settlements, cloud turtle and gameplay
stay 3D. The residency manager loads just the nearby desktop views.

## High-resolution active Alf vista

| Active layer | Native source | License |
|---|---|---|
| Alaska-Snowrange.webp (4096×942) | [Denali and the Alaska Range](https://commons.wikimedia.org/wiki/File:Denali_and_the_Alaska_Range_(9bb48405-142a-4f6d-af13-bf3fbc30ecb4).jpg), NPS Photo / Jacob W. Frank, 13410×3567 original | US public domain |
| Teton-Slatewall.webp (3072×1603) | [The Grand Teton](https://commons.wikimedia.org/wiki/File:The_Grand_Teton_(53503519799).jpg), NPS Photo / T. Chavis, 6000×4000 original | US public domain |

`tools/bake_alf_hd_ranges.py` uses those originals as `denali.jpg` and
`teton.jpg`, traces only the mountain edges, and crops/downsamples without
upscaling. Older `FarIsolation` and `NearTeton` files are historical
assets, not the active overlook layers. The two new images are stored as
mipped VRAM textures and streamed near Alf on desktop and handheld. Clouds,
towns and walkable land remain separately depth-composited and are not baked
into the mountain images.
