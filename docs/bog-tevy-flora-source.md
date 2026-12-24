# Native wetland plants — CC0 source decoding, manual placement only

Three exact LOD0 Tevy creator assets, [sparse cattails](https://tevy.dev/models/cattail-clump-sparse), [dense cattails](https://tevy.dev/models/cattail-clump) and [hanging moss drape](https://tevy.dev/models/hanging-moss-drape), are released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The pinned v1 source GLBs were actually downloaded and inspected; size, SHA256, decoder pins and source/derived data are recorded in [manifest](bog-tevy-flora-source.json). Full downloadable LOD0 masters remain outside the game project. These are produced environment foliage assets, not claimed to be scanned vegetation.

## Compatibility repair, not remodeling

The exact original GLBs require EXT_meshopt_compression and KHR_mesh_quantization, rejected by current Godot 4.8. The supplied offline authoring script uses the official pinned meshoptimizer decoder published with Three.js to decode every original compressed index and attribute, converts legal normalized integer values to equivalent float representation, preserves node transforms, original triangles, UVs, vertex colors, source normals and custom _WIND attribute in the glTF file. Basis Universal's official transcoder decodes the highest source mip to RGBA32; PNG stores the resulting pixels losslessly (no redraw, no reduced source resolution or re-compression artifacts). Retains source alpha mask cutoff, double-sided, roughness, normal map and material specular expression; no new material concept. Existing source KTX2 textures remain intact in preserved unmodified GLBs. The runtime engine may regenerate mipmaps; custom _WIND is retained in source asset data but Godot wind integration is not included.

## Tested actual native assets
- `assets/shared/world_detail/bog_plants/cattail_sparse/cattail_sparse.gltf`: all 2,800 source triangles; color 1024² with actual cutout and normal 512². Native bounds 1.858 × 2.500 × 1.898m. Source Y minimum -.301m, so seat at shoreline/water substrate and avoid path collision.
- `assets/shared/world_detail/bog_plants/cattail_dense/cattail_dense.gltf`: all 12,814 source triangles; exact same original source color and normal pixel maps as sparse clump. Native bounds 2.698 × 2.711 × 2.905m. Use as dense patch rather than uniformly repeating sparse assets. Original brown seed cylinders, dry blades and white fluff visible in native render. Y minimum -.301m.
- `assets/shared/world_detail/bog_plants/hanging_moss_drape/hanging_moss_drape.gltf`: all 238 original alpha-card triangles, 576×1024 color and 288×512 normal map. Native bounds 1.098 × 1.829 × .252m, **top anchored at Y=0** (bottom -1.829m). This is cutout hanging foliage, not sculpted hero-detail moss geometry; attach origin to branch/support, don't rest at the ground. Visually inspected three native renders with recognizable long drapes and source cutouts.

Each actual native Godot Compatibility scene passed 10/10 tests: load and mesh, UV/color attributes, highest source color/normal resolution, source alpha cutoff and double-sided, transparent/opaque pixels, exact triangles, source bounds, and live rendered image. No placement, gameplay, wind animation, collision, builder or release changes. This closes source staging for the requested cattail and hanging moss assets, not live integration. Lotus flower and seed, authentic buttressed/stilt roots remain open.

## Reproduction
Download source GLBs at pinned URLs in manifest, verify SHA256. Download the pinned decoder modules in manifest alongside the script files using their exact local names: meshopt_decoder.mjs, basis_transcoder.js, basis_transcoder.wasm, verify SHA256. Run from directory with source and decoder scripts:
```sh
node decode_tevy_foliage.mjs SOURCE.glb DECODED_DIR ASSET_ID
node decode_tevy_ktx.cjs DECODED_DIR/*.ktx2
python3 pack_tevy_native.py DECODED_DIR/ASSET_ID_decoded_geometry.glb OUTPUT_DIR
```
For native verification:
```sh
godot --headless --editor --path . --import
godot --headless --path . -s tests/bog_tevy_flora_source_qa.gd -- res://assets/shared/world_detail/bog_plants/cattail_sparse/cattail_sparse.gltf 2800
godot --headless --path . -s tests/bog_tevy_flora_source_qa.gd -- res://assets/shared/world_detail/bog_plants/cattail_dense/cattail_dense.gltf 12814
godot --headless --path . -s tests/bog_tevy_flora_source_qa.gd -- res://assets/shared/world_detail/bog_plants/hanging_moss_drape/hanging_moss_drape.gltf 238
```
Use real display with optional trailing `render` to capture the actual native render.
