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

## Mine Bee — authentic pickaxe blade tip attachment repair

- Exact source `0479a5103a16adf656a5e5ee0ffb1ee93626e299` → candidate `9a6e0d04806d3b492a40012e63d263299379cd21`. Removed erroneous Head authority from three authentic distal blade welded positions (8 source rows, 8 incident faces); all four neighboring original welded points are completely PickHand weighted, no head/hat face at those targets. The tip now follows the existing original PickHand like rigid metal. Only 58 existing JOINTS_0/WEIGHTS_0 BIN bytes changed: JSON, exact other BIN payloads, rest positions, index topology, UVs, normals, 3 images, original 30 bones, independent woven hat brim, lantern, goggles and basket preserved. No mesh substitute or cut.
- [Actual production worker A/B QA](../tests/mine_bee_pick_tip_qa.gd): 11/11 on genuine worker script `aef9d699710dfa71f0bfa17d2b66f3c233dcc179`; 96 live strike/wing samples 449→157 whole-mesh high strain incidences, peak 2.230845→1.903945; tip-to-wrist rigid reference drift 0.103441m→0.0m. Identical 30 control matrices and original 1,600-frame local work-route trajectory, repeated chip/work stops, independent wing beat, original fart retained. Scoped exact MineBee/Anime/Speech/lantern dependencies in native local fixture, dormant touchscreen flag stub, not full game/device/online route certification.
- [Native close before/after](../tools/rig/qa/evidence/mine-bee-pick-tip-close.jpg) clearly shows the previously stretched pickaxe incorrectly stuck to goggles, now a clean independent pointed blade moving with the wrist. [Assembled real worker](../tools/rig/qa/evidence/mine-bee-pick-tip-full.jpg) preserves recognizable appearance. Standard signed source screen 5,418→5,333 severe incidences; residual broader abdomen/head/wing roots remain, peak 4.603 synthetic. Source raw 30/15,017 weighted+textured/30 used and exact original 8,148 triangles. No release.
- [Reproducer](../tools/rig/refine_mine_bee_pick_tip.py) pins exact original, asserts all four blade-neighbor authorities, preserves every other byte. [Native matrices](../tools/rig/qa/evidence/mine-bee-pick-tip-native-poses.json.gz) for all 96 actual source motion samples (candidate matrices byte-identical). Existing prior actual woven brim separation remains, both mesh nodes unchanged.
