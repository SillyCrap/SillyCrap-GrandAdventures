# Live Bee Cave turtle — articulated sleeper, structural shell preserved

The original upside-down traveler is a 16,006-vertex, 10,348-triangle fused
scan with four raised reptilian feet, extended neck/head, jaw, painted
cloth, lanterns and a broad load-bearing shell. The new `turtle_rigged.glb`
keeps every original position, normal, UV, triangle and material texture
unchanged, while adding a 17-joint weighted skeleton for the neck/head/jaw
and all four upper/lower/claw limb chains. The original GLB remains as fallback.
The separately baked distant cloud-turtle impostor is not a live creature
and is untouched.

The shell bone remains rigid; the protected central belly/court vertices
are exclusively Shell-weighted, while feet/neck move gently. The old cave
artwork-scale breathing/rocking and the independent standing collider,
Queen's court, stairs, basin, water and textiles stay as authored. A localized
visual modifier only rotates the weighted sleeping joints.

Rebuild:
```
python tools/rig/build_turtle_rig.py assets/models/props/turtle.glb assets/models/props/turtle_rigged.glb
```

Native Godot 4.8 inspection: five checks passed (17 skin bindings, weighted
mesh, rigid Shell in rest/breath/stronger limb pose), nine front/side/rear
captures inspected. Actual full Main reached four checks (live turtle
selection, modifier, rigid central skin, original collider) but a concurrent
memory-pressure termination prevented the remaining checks in that run.
A separate lightweight production-cavern fixture then passed all seven
checks: calls the actual `Valley._cavern()` builder, verifies the new live
skin and modifier, checks more than 1,000 central vertices have only Shell
influence, checks original independent standing cylinder, stands actual
Stiffles and Larry Pet collision bodies on the court using their normal
move_and_slide support, verifies live head/limb rotation and unchanged
Shell/standing platform transform.

```
godot --headless --path . --fixed-fps 60 --script res://tests/sleeping_turtle_rig_qa.gd
```

This is a source-preserving animation-preparation and live localized motion
pass, not a remesh or a full mine-to-Queen route regression.
