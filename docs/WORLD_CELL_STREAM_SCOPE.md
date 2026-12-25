# Native physical streaming slice (candidate, default OFF)

This advances WORLD_STREAMING_CANDIDATE.md beyond its scheduling reference. No Main, MountainLevel, Terrain or BakedLand production caller yet; do not advertise full world streaming.

## Adapter

scripts/land/cell_stream.gd is an explicit opt-in Node3D, gated by --experimental-baked-cell-stream. The caller passes an exact prepared bake generation, its existing [near, plain] cell mesh pairs, existing skin material and physical side length (SKIN.CELL * bake.step). BakedLand.ours, mountain-rock press/bowl cuts belong to the bake owner before this call, once per generation; adapter does not modify source or reroll geometry. Future manifest should supply stable grid keys; current compact bakes lack those so generation-qualified ordinal and spatial AABB are used, not a guessed grid index. Existing Mesh and Material references are passed to unmodified SKIN.show(), creating the same original near/plain LOD pair and exact ConcavePolygon collision shape, attached to one per-cell StaticBody3D in the land group.

Manifest preparation creates no visual or physics nodes. Request near IDs via interested(world_point, radius), inclusive overlap covers both seam providers. Main engine thread publishes only requested cells once. Identity root transform is mandatory because baked meshes are already in world coordinates. State ATTACHED is not READY. Wait at least two physics frames and certify with actual authored ray segments intersecting the correct registered body; empty, invalid, missed or premature probes fail. can_arrive requires overlapping cell IDs and explicit additional dependencies; dead/deleted certified bodies fail closed. No eviction or texture/mesh quality changes.

Integration outline (deliberately not shipped): after once-only bake preparation, create adapter and configure with bake.cells and bake.land().skin(), attach it under identity root. Scheduler asks interested near authoritative seats/reserved destinations, publishes bounded numbers per frame, certifies actual route collision before admitting travel. World adapter still must provision independent props/scatter/caves/seams, metadata, stable actor registrations, save/quest/transport state and readiness. A single loaded .res still decodes the full baked resource; this slice proves deferred physical object instantiation only. Do not replace BakedLand.build() by this helper globally until all authored region and renderer gates pass.

## Native scope QA

Godot 4.8 stable headless, using exact current production scripts land/skin.gd, visual/how_fine.gd, land/features/cave.gd and land/path.gd copied from main; synthetic cell meshes, not production bake geometry. Run from full project:

    godot --headless --path . --script res://tests/cell_stream_scope.gd -- --experimental-baked-cell-stream
    godot --headless --path . --script res://tests/cell_stream_scope.gd

Verified **34/34 opt-in, 2/2 default-off** in isolated native scope. The test creates three paired cells; initial state has zero physical/render nodes. Requests exact original near/plain pair; compares original SKIN.show reference output (mesh references, same material, exact face array, same LOD distances). Far cells have no ray hits until requested, proving physical absence rather than hiding. Adjacent slope has 39 actual ray-checked samples and a real CharacterBody3D capsule traversal from x=1 to x>18, grounded >150 physics steps, without falling through seam. Then future far destination is attached and physically ray-certified, old cell retained. Duplicate requests, wrong/empty/same-frame probes, unmapped overlap and deletion of certified collider are rejected safely.

This is real native physical proof in a small isolated synthetic route. It does not certify actual StumpHome, LowerSlopes/HighMountain bakes, all-route collision, production load savings, memory, asset streaming, graphics or real multiplayer. Default production remains unchanged; no release or gameplay integration until authored bake tests/cross-region routes and full acceptance gates.
