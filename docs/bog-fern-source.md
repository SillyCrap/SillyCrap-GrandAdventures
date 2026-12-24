# Swamp fern source — native verified, manual placement only

[Poly Haven Fern 02](https://polyhaven.com/a/fern_02), scanned by Rob Tuytel and modeled by Rico Cilliers, [CC0](https://polyhaven.com/license). The complete unmodified 8K and 2K GLTF packages and standalone 16-bit alpha PNGs were downloaded from the publisher and checked by exact file size/MD5 against the pinned [source manifest](bog-fern-source.json). The full 8K originals (including all source PBR maps and alpha) are retained outside the game repo.

The native 2K model at `assets/shared/world_detail/bog_plants/fern_02/fern_02.gltf` preserves all four original distinct frond clump meshes and their geometry, UVs and normals, with 6,232 triangles total. The author's GLTF declares alpha MASK but links an RGB JPEG without opacity; this derivative combines the exact decoded original 2K color with the original 16-bit alpha converted to 8-bit (round/257), preserves alpha scissor and double-sided rendering, binds the source ARM red channel as AO, and preserves original normal and packed roughness/metallic JPEGs. This is a source-based material restoration, not an invented low-poly plant.

Godot 4.8 native Compatibility import + actual render: **17/17 checks**, four independent clumps, 2K diffuse/normal/PBR bindings, alpha scissor, actual transparent and opaque pixels (13,664 / 2,404 sampled), all original triangles. Native render inspected; real serrated leaf silhouettes visible, no opaque rectangles. Exact native clump dimensions (X/Y/Z in metres):
- fern_02_b .990 × .428 × .894
- fern_02_c .874 × .349 × .765
- fern_02_a .552 × .287 × .613
- fern_02_d .573 × .213 × .593

The original four-node arrangement is an example source kit, **not** a layout. Break out individual named clumps when hand placing around wet rocks, scale uniformly for larger silhouettes, sink approximately 1.4–3cm at native size to hide base, and avoid walking lanes. No automatic building slot, wind behavior implementation, collision, release, or actual world placement.

Reproduction: download each listed source file to its original relative name for either resolution; verify MD5 and byte count. Run `python3 docs/prepare_bog_fern.py SOURCE_2K OUTPUT_DIR`. Native QA: `godot --headless --editor --path . --import` then `godot --headless --path . -s tests/bog_fern_source_qa.gd`. Optional `-- render` with real display.

Remaining specific wetland requests:
- Tevy [Sparse Cattail Clump](https://tevy.dev/models/cattail-clump-sparse), CC0 v1, exact original [GLB](https://tevy.dev/models/cattail-clump-sparse/v1/lod0.glb) 312,980 bytes, SHA256 81fed6c7009e059466f3da372bfd68c9c8595f27bcd06b664e6cd567bbdb751f. Downloaded, 2,800 triangles; KTX2 color/normal, alpha mask. Native Godot import fails required EXT_meshopt_compression and KHR_mesh_quantization. Source remains available outside repo, not a verified native model. Dense variant and hanging moss drape remain candidate only.
- [Indian Lotus Nelumbo nucifera](https://sketchfab.com/3d-models/cc0-indian-lotus-nelumbo-nucifera-d69e1be5895f40e484f0db472a721c2f), source ffish.asia / floraZia.com CC0 scan, direct actual source file not obtained; Sketchfab download requires sign-in. Do not substitute water lily for true lotus (no claim complete).
