# Shared game assets

Use the files in this repository on `main`. A clean Godot 4.8 import builds the resources below from source. No agent workspace, chat attachment or private Drive session is needed for these builders.

## Static timber

[TimberBatch](../scripts/visual/timber_batch.gd) makes planks, rails, posts and braces in metres, relative to the parent. It has no texture dependency. Reuse one Material instance for each finish. Give the builder a cell size in metres, or use the 12 m default. Each occupied cell has one MultiMesh per material so five cameras can cull sections independently.

```gdscript
const TIMBER := preload("res://scripts/visual/timber_batch.gd")

func build_rail(parent: Node3D) -> void:
    var kit := TIMBER.new()
    var oak := Mats.dark_wood()
    for x in [-1.0, 1.0]:
        kit.box(Vector3(x, 0.5, 0), Vector3(0.16, 1, 0.16), oak)
    kit.beam(Vector3(-1, 0.9, 0), Vector3(1, 0.9, 0), 0.12, oak)
    kit.install(parent, "Rail")
```

Pass an optional orthonormal Basis to `box` after the material for tilted boards. `install` clears the builder and returns the group count. Its third argument toggles shadows. Keep interactive parts separate and add simple collision for physical walls and walkways. Examples include the [chasm trestle](../scripts/golden_chasm_room.gd) and [survey frames](../scripts/golden_survey_room.gd).

## Other builders on main

| Need | Entry point | Reuse notes |
| --- | --- | --- |
| Painted trim or a custom silhouette | [PaintedMesh](../scripts/visual/painted_mesh.gd) | Add local triangles, quads, boxes or beams. Call `install(parent, label)` once per group. The default material reads sRGB vertex colors. |
| Fractured ledges and snow caps | [Strata](../scripts/visual/strata.gd) | Pass a PaintedMesh to `ledge`, then a local transform, width, height, depth, seed, base color, cap color and snow flag. Bury the base and check clearance. |
| Cavern finishes | [CaveRockFinish](../scripts/cave_rock_finish.gd) | Use `profile("jade_shell")` unchanged for shared material. Call `local_profile("jade_shell", elevation)` before changing tint or shader parameters. Both use the same shader and relief map. |
| Amber entrance granite | [HiveGranite](../scripts/visual/hive_granite.gd) | `finish(mouth)` takes the world-space mouth position. The shader places faults and snow relative to that point. |
| Moving rope crossings | [RopeBridge](../scripts/props/rope_bridge.gd) | `RopeBridge.new().build(from, to, sag, dressed)` includes dynamic boards. Check both landings and run the party bridge test. |
| Photo horizons | [Residency guide](photo-vista-residency.md) | Keep the source credits beside the committed textures. Reuse the region loader and check independent views. The earlier private Cloud Dock pilot PNGs are outside this repository. |

## Reproduce

From the repository root, use a disposable save directory. The second command needs a display for transform readback and visible draw counts.

```sh
godot --headless --path . --import
godot --path . --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --script tests/timber_batch_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/chasm_route_live_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/bridge_party_qa.gd
```

For new reusable assets, add the source, its dependencies, author or license notes where applicable, an example and a test in the same change. Keep generated import caches local. Link the commit and any remaining hardware checks in the [shared checklist](WORK_CHECKLIST.md).
