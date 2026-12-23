# Mine bee: articulated worker, original appearance preserved

The original prop `assets/models/props/mine_bee.glb` is an authored fused scan with
15,017 source vertices, 8,148 triangles, embedded color/normal/roughness textures,
four distinct arms, two wings, two feet, two antennae and mining gear. It had no
skin or skeleton and only leaned as one rigid body. Its original GLB is retained.

The new `mine_bee_rigged.glb` preserves every original position, normal, UV and
index, plus all original texture bytes. The weighted 30-joint variant has an
actual thorax/abdomen/head/jaw hierarchy, two segmented antennae, two tapered
wing chains, four shoulder/elbow/hand chains and two hip/knee/foot chains.
Axe, lantern and the small held objects follow their respective wrists rather
than swinging the whole worker. The rig is imprecise outside tested pose ranges:
the source mesh remains fused, not a new retopology or remesh. No degenerate
mesh repair was necessary for this pass, and no replacement character was used.

Regenerate with:
```
python tools/rig/build_mine_bee_rig.py assets/models/props/mine_bee.glb assets/models/props/mine_bee_rigged.glb
```
Use the existing Godot importer. The worker script uses the new skinned model
when available, with the original retained as fallback. Hover route positions,
clearance, strike cadence, speech, fart effect and collision behavior are not
changed. Local rotations now produce actual wing strokes, a wrist-centered
pickaxe swing, and restrained feet, antennae and jaw motion.

Validation in Godot 4.8: independent mini-project import proved one
Skeleton3D with 30 joints, one retained mesh, 30 skin bindings and nonempty
native skin arrays. Six front/side rest, flight and mining-pose inspection
renders were checked; no gross tear was seen in those poses. The final
pickaxe swing was checked from both viewpoints. Native production class test:
```
godot --headless --path . --fixed-fps 60 --script res://tests/mine_bee_articulation_qa.gd
```
Five checks passed, including real model load, independent wing motions,
articulated chipping pose, repeated authored-style worker route/stop and
existing fart effect. This is scoped worker QA, not a walk-through of the
entire mine or approval of all possible joint motion ranges.

The Stiffles Guru model is intentionally static shrine sculpture, referenced by
`goat_shrine.gd` and `level.gd`; it is not a missing live character rig.
