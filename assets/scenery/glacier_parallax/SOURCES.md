# Glacier Overlook photographic horizon

| Layer | Photograph | Credit and license |
|---|---|---|
| NearSaentis.webp | [Mountains Säntis (Unsplash)](https://commons.wikimedia.org/wiki/File:Mountains_S%C3%A4ntis_(Unsplash).jpg) | Benjamin Dickerhof, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| FarTitlis.webp | [Windy mountains (Unsplash)](https://commons.wikimedia.org/wiki/File:Windy_mountains_(Unsplash).jpg) | Ricardo Gomez Angel, CC0 1.0 |

Both photographs are real Swiss Alpine ridges from different viewpoints. Their original skies are traced out by the SVG masks in `tools/glacier_photo_masks/`; cliff faces and snow cover remain photographic. Reimport at 1536 × 1024, soften the mask by ~0.95 px, copy it into the alpha channel, export WebP quality 83 and preserve mipmaps and alpha-border fix. The low, depth-tested cloud bank softens each cutout's foot; there is no added world fog or third draw. The effect is gated to cameras near Glacier Overlook, and off on Android/iOS. No terrain, crossing or water changes.
