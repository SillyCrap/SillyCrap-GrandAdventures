# Offline BakedLand cell packs (schema 1: proof, not production admission)

## Purpose and boundaries

The authored BakedLand resources contain the entire height/grid metadata, scatter, and compact near/plain mesh cell pairs in one compressed .res. Existing scene-node streaming receives that already loaded source. This offline tool prepares independent native mesh payloads without changing authored resources, live BakedLand, scatter, world coordinates, topology, material, collision, or route admission. No full-world or Steam Deck performance claim.

Compute the actual source SHA256 before calling:

    godot --headless --path . --script res://tools/land/pack_cells.gd -- source=res://assets/land/lower_slopes.res sha=<actual-64-character-sha256> out=res://assets/land/cell_packs/lower_slopes_<sha-prefix>

Output only under res://assets/land/cell_packs/ or user://land_cell_packs/. Existing output/staging is rejected. The authoring pass loads source once offline, fingerprints source and directly referenced files plus transitive non-script data dependencies, saves in a new flat staging directory, natively reloads and verifies every resource, checks hashes again, then atomically renames to fresh output. A wrong source hash, missing field/type/mesh, failed native roundtrip, external dependency, stale resource, existing output or failed save refuses publication. No approved .stream.res file is emitted or modified.

## Index + header + independent cells

- index.res, generic Resource meta pack_index: schema=1, source_sha/source_path/source_size_bytes, dependency_sha256, generation=basename:sha, PackedStringArray grid_keys, compact-order rows, header path/hash/bytes; native_route_certificate=false and admission_owner_verified=false.
- Compact key compact_i@x0,z0,x1,z1 formats 3 decimals using the actual merged near/plain AABB; each row's bounds retains all XYZ dimensions including true elevation. No altitude slicing of continuous slope. Rows retain shape_index, key, bounds, relative path, file SHA256/size and surface counts.
- header.res stores exact w,d,step,from,h,lies,maps,order,notes,strewn separately. Scatter stays legacy in the proof header; future scatter partitioning belongs to DRESS owner. Header can contain authored meshes (mine mouths), requested independently.
- cell_00000.res etc: schema/source_sha/key/shape_index, near/plain ArrayMesh pair. Deep-cloned native resource graph independently decodes even when original external material absent, with zero original monolith dependency. Native exact roundtrip gates persisted _surfaces dictionaries (raw compressed buffers/LOD indices/material graphs), actual surface arrays, primitive/format/name/count/index, blend shapes, AABB/custom bounds/lightmap, mesh metadata, material/resource properties and triangulated faces. Skin.show() uses near.get_faces() to construct ConcavePolygonShape3D; native proof compares that exact collision. Plain stays authored far mesh, never remeshed.
- Lazy open_index(source,out) hashes source/dependencies and only decodes index, never ResourceLoader-loads monolith. Public manifest is a detached deep snapshot. load_header() and load_cell(i) only decode requested native files after size/SHA/schema/source identity/key/bounds/shape_index checks; invalid paths, duplicate path, malformed row, omitted dependency or corrupted file refuse. Bad cell does not silently affect independent verified neighbor. Reader certifies source/dependencies at index-open snapshot, not later runtime terrain mutations.

## Native synthetic source proof

tests/baked_cell_pack_qa.gd writes a genuine compressed Godot 4.8 resource using actual BakedLand-shaped exported fields, 36 distinct continuous-height XYZ cells; two native surfaces per near/plain, compressed attributes, color, UV/UV2, real LOD indices, external shared textured material and accent; metadata mesh and scatter buffers. This is synthetic fixture data, **not shipped high/lower authored files**. Native ResourceSaver/Loader, all 36 pair and actual collision comparisons, source/hash/overwrite guards, detached manifest mutation, independent pack decode without original material, corrupt cell, malformed duplicate path/omitted dependency index, stale external dependency/source, and test-source restoration.

**153/153 native checks passed.** Standalone CLI also produced 36 packs from the restored fixture into fresh output. Measured fixture:
- Index 4,276 B; requested pair 10,812 B; full source 403,436 B.
- Header 78,775 B; all independent packs + header + index 471,045 B.
- Initial SHA/dependency/index open 2.58 ms; one pair decode/verify 0.80 ms; full source native load 2.93 ms. Tiny/noisy synthetic timings, initial request comparable to full decode. Source SHA reads all source bytes but avoids full ResourceLoader decode. Explicit count: index open 0 cells/0 header; selected pair 1/0; header request 1/1. Native complete verified sweep only by explicit requests.
- Authored shipped-file roundtrip, platform memory, route certification, runtime mutation handling and production integration remain untested/unadmitted.

Run:

    godot --headless --path . --script tests/baked_cell_pack_qa.gd

## Material/texture deduplication prerequisite (schema 2 design)

Schema 1 deliberately makes packs standalone to prove native parity. Deep-cloning common texture graphs into every cell can duplicate disk data and decoded resource/VRAM allocations across neighboring cells. Tiny fixture already demonstrates ~16.8% all-pack storage overhead (471 KB vs 403 KB source excluding small external source material); large PBR maps could inflate much worse. **Do not publish schema 1 as a production switch.** Current actual BakedLand.small() constructs ArrayMesh from geometry arrays without setting surface material; BakedLand.build()/Skin.show() apply one shared it.skin() material override. This reduces risk for those meshes, but actual bakes need native audit.

Proposed schema 2 source-pinned shared graph:
1. Authoring enumerates every near/plain and header mesh material slot and Resource graph. Create canonical content fingerprints of type, persisted property names/typed values, raw texture bytes/import metadata, shader source/parameters and source external file SHA. Exclude object IDs and save paths. Different sampler/render flags or texture content remain distinct. Preserve graph identity where behavior depends on it.
2. Store unique materials under materials/<canonical_hash>.res, common textures under textures/<canonical_hash>.res; manifest records each file hash/bytes and nested dependency identities; each cell row has ordered near/plain surface material keys. Mesh derivative can have material refs cleared solely for independent geometry serialization, maintaining raw buffers and slots; loader restores exact shared assignments before exposing pair and full raw-array/material/face parity must pass. Header auxiliary meshes use the same table. Existing shared it.skin() override stays shared, not cloned per cell.
3. A generation-local reader cache supplies one validated Resource per material hash and one texture object per texture hash, tracks loaded-cell references, evicts only unused resources after unload. Per-instance rendering customization may duplicate material override as required while retaining texture identity. A source/dependency edit invalidates generation, never silently affects another cell. No texture downsampling, atlas repack or quality loss.
4. Validate exact actual shipped resources before integration: adjacent/distant loaded cells and plain/header sharing material/texture object identity; different flags or pixel byte generate distinct key; corrupt shared resource fails closed; all faces exact. Measure disk, decoded object counts, CPU memory and VRAM in both renderers on Windows/Steam Deck with distant split-screen regions, plus resource release. No memory or FPS saving claimed until verified.
5. High mountain runtime press()/other terrain mutations must keep existing full fallback or get a newly certified compatible generation. No readiness/certification or authored terrain modifications are overridden. Continuous terrain XYZ AABBs remain whole; stacked rooms/caves/elevators use independent authored layer IDs/portal adjacency.
