# Honeycliff Crown

Photographic layer derived from Gregg Montesi’s [Lady Mountain, Zion Park](https://commons.wikimedia.org/wiki/File:Lady_Mountain,_Zion_Park.jpg), published under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Original: 6000×4000. The production cutout retains the original stone detail, with a hand-traced contour, a mild grade and no sky pixels. It was downsampled to 4096 pixels wide rather than upscaled. The cave rim beneath it uses separate, real 3D mesh surfaces.

To rebuild with Pillow: `python tools/bake_beelatis_massif.py "Lady mountain original.jpg" assets/scenery/bee_latis_massif/Honeycliff-Crown.webp`. Viewport gating and color compositing live in `shaders/bee_latis_massif.gdshader`.
