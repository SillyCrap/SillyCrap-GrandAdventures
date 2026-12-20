# Queen Bee: rig original wing membranes

Base `assets/models/folk/queenbee.glb` is exact Git blob `740ab2be3f1b93f3d9dac0bb4c0a9fd4a3f7a60c`; candidate `1ee615e133170ab952546c0adbed5b4368be833b`. This is a single-file asset swap, with the author tool at `rig_queen_wings.py` if desired.

Source scan has one textured primitive (45,026 raw vertices / 37,210 triangles), no skeleton or animation. After welding coincident UV-seam positions for analysis, the cape and wing branches are on the principal connected surface rather than four detachable meshes. Distal posterior region exposes four positive anatomical branches. A root plus four individual hinge bones skin the existing geometry along those topological branches. The attachment weights taper at the body and at the cape trim, without duplicating any wing or moving any rest geometry. Symmetric same-side coupled strokes are informed by [forewing–hindwing coupling](https://doi.org/10.1016/j.jinsphys.2019.103936), but the original authored six wingbeats/second were a deliberately readable game pose, not biological frequency. The first demonstration was slowed further to show how both pairs hinge.

Source positions, normals, UVs, material mapping, and index/image bytes are unchanged. In Godot 4.8, the UV/position face fingerprints and original 37,210 triangles exactly matched despite importer ordering differences. Existing wing point movement at model scale is roughly 0.089 m on the outer pair and 0.045 m on the inner pair; all 41,940 sampled body points remain fixed during an isolated cycle. The stage-only comparison is slowed so players can see both original wing pairs articulate.

Live Main fixture (`tests/queen_wings_live_qa.gd`): NPC's ordinary `idle` animated those wings, while existing cave hover still rose ~1.276 m over the initial settling span. The actual map-gated bear story path still accepted all five honey transfers, relocated the Queen's home, and triggered the thanks dialogue. Collision/controller, voice, hover code, quest logic, crown/cape/staff and texture-quality hooks were not edited. No mobile FPS benchmark or fresh installer asserted.

`python rig_queen_wings.py SOURCE.glb RIGGED.glb` requires NumPy, SciPy, Pillow. Native motion comparison: `Queen Bee - Original Wing Rig.mp4`, 100 frames. Native rig log `qa.log`, gameplay regression `live.log`.

## Real-time wingbeat update

The live clip now runs at 14 Hz. The [retime tool](../tools/rig/retime_queen_wings.py) changes the animation time grid, not geometry, skin, pose keys or textures. The Godot importer bakes this take at 120 Hz so the 14 Hz cycle retains its intermediate positions. The [actual Main test](../tests/queen_faster_live_qa.gd) measured 14 loops in a second and reran the original hover and five-honey quest. The smaller bog pollinators now use pinned 14 Hz hinges and a faint close-only pair of motion marks; their original path, ambient behavior and perch pose are unchanged. [Bog native hinge check](../tests/bog_worker_buzz_qa.gd) counts the beat and verifies the marks turn off at a perch and farther away.

The Queen also gets [close rear-wing speed marks](../scripts/queen_wing_lines.gd), depth-tested and faded by viewing angle and distance. They do not replace the original wings and cull past about seven meters. Native Compatibility visual review and the complete wing/hover/honey quest regression passed.

## Flexible honey and lower-body follow-through

The baked solid pad is removed. [The asset author tool](../tools/rig/remove_queen_honey_pad.py) uses the original 14 Hz GLB at 83adcde. It removes 963 baked golden triangles, rebuilds the exposed underside and lining, and adds two lower-body morphs. All retained original surface attributes, texture images, bones and animations are preserved. Neither a larger collision body nor a replacement honey prop is baked into the Queen.

[The honey effect](../scripts/queen_honey_drip.gd) lets the abdomen droop when airborne, then spread and settle when seated. A damped spring gives the honey drag on acceleration; the floor puddle stays put while a strand stretches and breaks as she lifts. Droplets fall in world space and do not interact with gameplay. The NPC only rests briefly on supported, sufficiently level ground near players; the quest still controls her relocation. The [Main regression](../tests/queen_honey_live_qa.gd) drives a full seated cycle as well as the original flight and five-honey quest.

The heavier flight pass pulls the rounded lower belly down independently of the upper chest, easing into the floor-limited seated spread. Drip roots follow the same deformation, so they stay attached while the belly swings.

## Held props and loose legs

[The hand-prop author](../tools/rig/queen_add_hand_props.py) shapes the real horizontal dipper and its grasp together, rather than moving the separate golden curl. The supporting claw and jar brace independently. The baked drip between the jar and spoon stretches gently during the gesture. The live hand gesture is independent of the wing loop.

[The loose-leg author](../tools/rig/add_queen_loose_legs.py) adds one actual bone per foot to the deep-sag/hand-prop asset. Only the intended lower-leg weights change. The dynamic driver lets the legs lag and flex with two slightly different spring timings, then returns them to the original seated pose. The same driver sheds small pooled, visual-only honey drops outside a sharp turn, detached in world space after they leave the rim. [Motion QA](../tests/queen_honey_motion_qa.gd) checks independent leg swing, seated settling, both spill directions, idle/distance culling, and outward travel; [Main QA](../tests/queen_honey_live_qa.gd) also checks the hand gesture and the existing quest.

The flight pass adds feathered afterimages to the tapered anime strokes. Only the wing area is blurred; the face, pot, and wider screen remain sharp. The per-NPC effect fades away into the settled pose, retains the original 14 Hz animation, and uses normal depth testing and near-view culling in Compatibility as well as the other renderers.

## Pinned cape cloth

The [cape author](../tools/rig/rig_queen_cape.py) splits the original velvet/trim into its own render surface. It keeps every visible source triangle and the original textures. Geometry shared with the body stays pinned at the seam, and the old belly shape no longer pulls the lining, and wing, foot, pot and spoon controls remain separate. A small 3×3 position-based cloth grid pins the shoulder row; its six loose nodes follow travel and turns, flutter, and damp back to the seated shape. A rear backstop and a seated floor limit replace extra collision bodies. [Motion QA](../tests/queen_honey_motion_qa.gd) checks pinned shoulders, measurable hem travel and settling, plus the existing directional honey and leg motion.


The collar-only release gives the velvet its own position, UV, weight and neutral morph buffers. Below the collar, the restored edges shift off the torso and no longer share stitch vertices with it. The shoulder stays pinned (the cape remains worn); the sides and hem follow only the cloth grid. The native motion test checks that no body-surface triangle uses a cape bone.

[Honey vapor](../scripts/queen_pot_smoke.gd) replaces the original static ornamental curl; [the asset tool](../tools/rig/remove_queen_baked_curl.py) removes only the known detached 630-triangle component, not the dipper. A nine-slot pool creates feathered procedural amber wisps at the jar's moving lip. Born wisps rise and drift in world space, fade away, and stop emitting when players leave. The jar and spoon gesture is unchanged.

The wing clock loops the original 14 Hz wing animation continuously in flight. Once the Queen actually settles on her seat, it holds the neutral wing pose with randomly spaced, brief flicks. Taking off restores the normal wing loop immediately. The existing close-range blur still follows her flight state, not the seated twitch.

[The side-fur repair](../tools/rig/restore_queen_low_join.py) puts 255 gold and black abdomen triangles back on their original body skin rather than letting them follow the cape. It also reconnects the lower sag transition to stop short edges from stretching into long strips. The center still hangs just as far, the cape stays attached only at the collar, and the source wing/prop animation and ambient smoke are preserved.
