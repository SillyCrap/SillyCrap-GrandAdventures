# Cloud Dock stone, scoped materials

- Headwall: [Poly Haven Rock Face](https://polyhaven.com/a/rock_face),
  [CC0](https://polyhaven.com/license), 1K diffuse / OpenGL normal / roughness
  from the [provider manifest](https://api.polyhaven.com/files/rock_face).
  Downsample to 512² with Lanczos, use a cooler partially desaturated albedo
  (RGB shade multipliers 1.00/1.04/1.095, luma gain 1.26, chroma retention
  0.27), and store the normal R/G plus linear roughness as B. The relief
  texture's blue channel is not normal Z. The headwall shader uses linear
  reads on that texture; the albedo is sRGB.
- East Freight footings: project Cliff and Gorge Town source color atlas,
  available in the existing project Drive. The checked-in textures are the
  stone-only derivatives; no source atlas, mesh, or private sharing URL is
  included. Reproduce the 512² pair with
  `tools/bake_cliff_atlas_patch.py --profile cloud-dock --normal-out ...`;
  normal vectors are a restrained approximation from the color crop.

All four maps repeat with mipmaps. Footing art is confined to the East Freight
foot sockets; this is not a shared ground shader change.
