# World material bank pass: snow, woven flags, and fitted stone

This pass replaces still-flat legacy surfaces with maps already checked
into the project. It does not repaint the terrain globally, move objects,
or change collisions or the world layout.

| Surface | New finish |
| --- | --- |
| Legacy snow shells and drift meshes | Poly Haven Snow 02 color, normal, and roughness from the [shared detail kit](../assets/shared/world_detail/README.md). World-space mapping avoids a different-sized speckle on each drift. The existing fade on drift edges still works. |
| Prayer flags on town plazas, the canyon, and the summit | ambientCG Fabric 016 from the same kit. The weave and nap sit underneath the existing dye and stamp. The cloth still moves on the same instances; it gains no additional meshes or passes. |
| Shared house plinths and Lantern Town shop foundations | The archive's [fitted stone crop and normal](../assets/textures/cloud_dock_stone/SOURCES.md), rather than wrapping worn plaza cobbles up a wall. Kept opaque, matte and snow-aware. |

Scope for follow-up: inspect untextured or placeholder surfaces first.
Keep existing project models, readable region palettes and placement masks.
Don't run one replacement material across functioning water, ice, honey
surfaces or ongoing terrain and layout work.

## Verification

`godot --headless --script res://tests/world_material_bank_qa.gd` instantiates
the actual house, flag span and drift and checks map bindings and original
collision count. For the native Compatibility rendering fixture, set
`WORLD_MATERIAL_SHOT` to a writable absolute PNG path and omit
`--headless`. This is a material comparison, not mobile benchmarking.
