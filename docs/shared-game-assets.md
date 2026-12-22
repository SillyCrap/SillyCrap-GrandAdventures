# Shared game assets

Use the files in this repository on `main`. A clean Godot 4.8 import builds the resources below from source. No agent workspace, chat attachment or private Drive session is needed for these builders.

For license-checked candidates and planned imports, see the [world asset shortlist](world-asset-shortlist.md).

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

## Landmark references and playable examples

[Placement notes](landmark-placement.md#owner-concept-references--dec-19-2026) describe the original landmark references. The following scenes run from source without the images. Reuse their builders and preserve a single instance of each landmark per world. See also the [shader shortlist](godot-shader-shortlist.md).

| Reference | Where to edit | Camera IDs and checks |
| --- | --- | --- |
| Green gorge with shelf homes and honey jars | [Walter’s Penguin Town](../scripts/penguin_town_first_pass.gd) is installed by [ClimbTowns](../scripts/climb_towns.gd). Keep ramps, upper galleries and doorway collision together. | `spires_market`, `spires_town`, `spires_homes`, `spires_inside`. [Support and clearance](../tests/penguin_spires_qa.gd) and [walk each room](../tests/penguin_spires_route_qa.gd). |
| Four lower cliff streets and two falls | [Spires gorge](../scripts/visual/spires_gorge.gd) grades the real heightfield, seats three rock meshes and caps all four rope entries. Keep the town's side-street widths in sync with its survey constants. The [honey channels](../scripts/visual/spires_honey_runoff.gd) use the visible ground triangles. Use `stone_finish(true)` for masonry courses on a tower and the default with painted vertex colors for natural rock. | `spires_banks`, `spires_gorge`, `spires_valley`, `spires_street`, `spires_takeoff`. [Walk lower rooms](../tests/spires_cliff_walk_qa.gd), [cross both ropes](../tests/spires_ropes_qa.gd) and [check the falls](../tests/spires_honey_runoff_qa.gd). |
| [Belton’s furnace and workshop](WORK_CHECKLIST.md#beltons-brassworks--art-04) | [Mount Gloom Wharf](../scripts/mount_gloom_wharf.gd) installs [Brassworks](../scripts/brassworks.gd) in the original crane frame. Its workshop and furnace face the side aisle at deck height. Use the wharf transform for waypoints. The prop models are from the [shared kit](../assets/shared/world_detail/README.md) and stop drawing at 32 m. Leave room for the moving load behind the guard. | `brassworks`, `brassworks_grate`, `brassworks_lane`. [Visit the shop](../tests/brassworks_qa.gd) and [split five seats between the hub, two cliffs and freight yard](../tests/spires_freight_party_qa.gd). |
| Paired watchtowers over a snowy drill yard | [Cheeks’s Chick Camp](../scripts/chick_camp.gd) is attached by [Folk](../scripts/folk.gd) after assigning routines. Reuse the existing squad. The camp anchor and graded, rounded approach are in [the landform plan](../scripts/chick_camp_landform.gd), shared with the native mountain terrain. The [three training terraces](../scripts/chick_camp_training.gd) include native paths, physical obstacles, optional independent seat timing, and the real rope bridge/tread. | `camp_gate`, `camp_wide`, `camp_yard`, `camp_obstacles`, `camp_site`. [Walk the camp](../tests/chick_camp_qa.gd), [follow the drill](../tests/chick_drill_qa.gd), and [run the expanded courses in Main](../tests/chick_camp_training_main_qa.gd), [verify two new independent platoons](../tests/chick_camp_recruits_qa.gd) and [Main roster activation](../tests/chick_camp_recruits_main_qa.gd). |
| Lantern hall with boots and trousers | [Boots and Pants Club](../scripts/boots_pants_club.gd) already sits on the bend uphill from the pirate split. Keep the boardwalk joined to the climb. | [Check hall, boardwalk and trail](../tests/boots_pants_club_qa.gd). |

For a repeatable comparison, pass one camera ID to [world_views](../tools/qa/world_views.gd) with a writable absolute output directory. Use a display for captures. The route checks below run headless. The five-region check covers independent views, not online multiplayer or frame time.

```sh
godot --path . --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 --script tools/qa/world_views.gd -- /absolute/output camp_wide
godot --headless --path . --fixed-fps 60 --script tests/chick_camp_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/chick_drill_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/penguin_spires_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/penguin_spires_route_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/spires_cliff_walk_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/spires_ropes_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/spires_honey_runoff_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/brassworks_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/spires_freight_party_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/five_regions_qa.gd
```

## Reproduce

From the repository root, use a disposable save directory. The second command needs a display for transform readback and visible draw counts.

```sh
godot --headless --path . --import
godot --path . --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 --script tests/timber_batch_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/chasm_route_live_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/bridge_party_qa.gd
```

For new reusable assets, add the source, its dependencies, author or license notes where applicable, an example and a test in the same change. Keep generated import caches local. Link the commit and any remaining hardware checks in the [shared checklist](WORK_CHECKLIST.md).
