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
