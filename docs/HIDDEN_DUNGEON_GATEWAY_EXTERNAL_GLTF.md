# Native visual-only hidden paifang: lossless standard glTF asset

The exact high-quality, self-contained 31,128,228-byte GLB candidate SHA256 `ad4c42477d78c6033ccb8cffbe8827db31fb8ba2ec90e00e31a691e0df75a9d7` is preserved as a master. It was transported losslessly to standard glTF 2.0 using conventional external geometry and PNG image URIs, without lowering resolution, simplifying geometry, recompressing images, or changing materials. Production import path (visual-only):
`res://assets/models/dungeons/hidden_paifang/hidden_paifang.gltf`

Keep all five files together at the same relative paths and filenames. The external geometry buffer is the exact 10,212,744-byte geometry prefix of the verified GLB binary chunk. Accessors and their six geometry bufferViews are identical; nodes, scene, mesh, materials, textures, samplers and both UV streams are unchanged. The three embedded PNG payloads are copied verbatim into URI images; the original image-only bufferViews are removed and the buffer length/URI updated. Exact asset hashes, source hash, image payload offsets and lengths are recorded in `docs/asset-audits/hidden-paifang-externalization.json`. This standard glTF representation is directly importable by Godot without assembly or custom loader.

Native Godot 4.8 GLTFDocument loaded both original GLB and external glTF in the same process:
- **37/37 equivalence checks** passed, including directly comparing all six native mesh arrays (vertices, normals, tangents, UV1, UV2, triangle indices), same geometry bounds, scene transform, surface and topology counts, native PBR values and channel bindings.
- All three imported 4K textures had exactly equal native decoded RGB pixel bytes (50,331,648 bytes each), format and mipmap state.
- External asset generated actual triangle collision in the isolated QA fixture; 121/121 aperture rays passed and a positive pillar control hit. Bounds remain 8.874689 × 5.364189 × 3.191215 m.
- No visual quality, geometry or UV differences are introduced by the file-format packaging. Original standalone authoring and exact GLB reimport visual proofs remain valid, not game screenshots.

## Reproduce standalone

```sh
python tools/art/externalize_hidden_paifang_glb.py /tmp/paifang-baked/HiddenPaifang_StoneStructure.glb /tmp/paifang-external/hidden_paifang
```

The converter checks the exact expected GLB SHA and shape of the source chunk/view layout before conversion. It fails closed if a different/unreviewed source is supplied. To run the native same-process fixture:
```sh
cp /tmp/paifang-baked/HiddenPaifang_StoneStructure.glb /tmp/paifang-external/
printf 'config_version=5\n[application]\nconfig/name="Portal external equivalence"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > /tmp/paifang-external/project.godot
cp tools/art/test_hidden_paifang_external_equivalence.gd.review /tmp/paifang-external/native_external_equivalence.gd
godot --headless --path /tmp/paifang-external --script res://native_external_equivalence.gd
```

The asset is **visual-only**; it does not activate or place a portal and contains no baked lightning, fog, spectral claws or VFX membrane. Terrain clearance, checkpoint/return, hero traversal, optimized production collision, live runtime effects and device performance are not certified. The earlier dark and neutral editable authoring masters and exact high-detail GLB remain preserved.
