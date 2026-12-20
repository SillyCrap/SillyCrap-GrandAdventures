# Queen Bee: rig original wing membranes

Base `assets/models/folk/queenbee.glb` is exact Git blob `740ab2be3f1b93f3d9dac0bb4c0a9fd4a3f7a60c`; candidate `1ee615e133170ab952546c0adbed5b4368be833b`. This is a single-file asset swap, with the author tool at `rig_queen_wings.py` if desired.

Source scan has one textured primitive (45,026 raw vertices / 37,210 triangles), no skeleton or animation. After welding coincident UV-seam positions for analysis, the cape and wing branches are on the principal connected surface rather than four detachable meshes. Distal posterior region exposes four positive anatomical branches. A root plus four individual hinge bones skin the existing geometry along those topological branches. The attachment weights taper at the body and at the cape trim, without duplicating any wing or moving any rest geometry. Symmetric same-side coupled strokes are informed by [forewing–hindwing coupling](https://doi.org/10.1016/j.jinsphys.2019.103936), but the original authored six wingbeats/second were a deliberately readable game pose, not biological frequency. The first demonstration was slowed further to show how both pairs hinge.

Source positions, normals, UVs, material mapping, and index/image bytes are unchanged. In Godot 4.8, the UV/position face fingerprints and original 37,210 triangles exactly matched despite importer ordering differences. Existing wing point movement at model scale is roughly 0.089 m on the outer pair and 0.045 m on the inner pair; all 41,940 sampled body points remain fixed during an isolated cycle. The stage-only comparison is slowed so players can see both original wing pairs articulate.

Live Main fixture (`tests/queen_wings_live_qa.gd`): NPC's ordinary `idle` animated those wings, while existing cave hover still rose ~1.276 m over the initial settling span. The actual map-gated bear story path still accepted all five honey transfers, relocated the Queen's home, and triggered the thanks dialogue. Collision/controller, voice, hover code, quest logic, crown/cape/staff and texture-quality hooks were not edited. No mobile FPS benchmark or fresh installer asserted.

`python rig_queen_wings.py SOURCE.glb RIGGED.glb` requires NumPy, SciPy, Pillow. Native motion comparison: `Queen Bee - Original Wing Rig.mp4`, 100 frames. Native rig log `qa.log`, gameplay regression `live.log`.

## Real-time wingbeat update

The live clip now runs at 14 Hz. The [retime tool](../tools/rig/retime_queen_wings.py) changes the animation time grid, not geometry, skin, pose keys or textures. The Godot importer bakes this take at 120 Hz so the 14 Hz cycle retains its intermediate positions. The [actual Main test](../tests/queen_faster_live_qa.gd) measured 14 loops in a second and reran the original hover and five-honey quest. The smaller bog pollinators now use pinned 14 Hz hinges and a faint close-only pair of motion marks; their original path, ambient behavior and perch pose are unchanged. [Bog native hinge check](../tests/bog_worker_buzz_qa.gd) counts the beat and verifies the marks turn off at a perch and farther away.

The Queen also gets [close rear-wing speed marks](../scripts/queen_wing_lines.gd), depth-tested and faded by viewing angle and distance. They do not replace the original wings and cull past about seven meters. Native Compatibility visual review and the complete wing/hover/honey quest regression passed.

## Rounded honey seat and drips

The flat gold at the bottom of the original sculpt is her existing honey seat, not a stinger or a prop that needs deleting. A [localized recontour](../tools/rig/recontour_queen_honey_seat.py) tucks and rounds the lower golden rim without changing her seated pose, cape outline, crown, original UVs and textures, triangle count, or her four wing hinges and time keys. The edit stays below the lowest eight percent of the model height; the selected seat’s footprint shrinks about 14% and its contour gains thickness. Reproduction uses the original 14 Hz GLB at commit 83adcde as input.

[Three small honey outlets](../scripts/queen_honey_drip.gd) stretch downward from the abdomen and rear cape edge. Beads detach into world space and fall under a visual-only gravity curve, with no pickup, collision or quest action. See [drip unit check](../tests/queen_honey_drip_qa.gd) and [actual Main regression](../tests/queen_honey_live_qa.gd) for culling, drop visibility, original 14 Hz wing loop, cave hover, and the real five-honey quest.
