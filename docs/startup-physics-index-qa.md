# Startup: land-scatter physics shape index (2026-12-24)

## Why

The experimental staged full-world host timed out after 250 s while the background mountain worker was in `land/things.gd:_put` (high mountain rock dressing). Each tree/rock collider asked the PhysicsServer for the current shape count before appending. In a worker, that synchronous read can wait for a main-thread/physics-frame roundtrip. The existing `Dress.dress` creates a fresh Things body per land; its own `_put` is the only writer of its collision shape list. It already owns the exact insertion order.

## Change

Track the next append index locally instead of making the per-shape synchronous query. Continue to call the exact same `PhysicsServer3D.body_add_shape` using the same Shape3D RID and same Transform3D, in the same order. No mesh, density, collider dimensions, collision layers, authored placement, or visual quality change. `_by_shape` maps the original physical indices the same way. If a future system inserts/removes shapes on an existing Things body outside this method, it must preserve the same index contract.

## Native QA

Run `godot --headless --path . --max-fps 60 --script res://tests/land_things_shape_index_qa.gd` using an imported Godot 4.8 checkout. It runs the former server-read path and the new local-index path in separate detached workers, each with 600 native shapes. For every index, verifies count, correct RID, original transform and exact `_by_shape` mapping.

Observed on 2026-12-24: **PASS** all 600 RIDs/transforms/mappings on both paths. Former worker enqueue/read loop **9,957,461 μs**; new enqueue loop **916 μs**. The server state was synchronized and verified *after* both worker loops; the new timing is not a measure of end-to-end world physics registration. There were unrelated headless-exit resource warnings, not shape data failures.

This is a targeted microbenchmark, not a whole-game loading speed claim. Actual full-world staged lifecycle and real graphical startup remain separate release gates. No release or tag changed.
