# Casey overdrive

Hold the normal sprint input at full movement on fairly level, solid ground. Casey buckles forward, skids on his chin, and keeps driving with his hind legs. His hat and original labeled brown bottle trail and return. The glass physically leaves the left pouch; the same skinned bottle follows the existing sprint, strike, and swig transforms. The generic bottle mesh is not rendered for his playable rig. The old NPC and its prop behavior are unchanged.

Both ears are individually attached to Casey’s head, not his hat. The rounded crown has short swept locks and a directional strand tile whose palette was sampled from the original mane. The hat keeps the original felt albedo. The dock and hair trail independently. See [animal movement references](animal-movement-references.md).

To regenerate in a scratch directory with the original `casey.glb` and NumPy/Pillow installed:
1. Run `tools/casey/add_casey_full_limbs.py`.
2. Run `tools/casey/hat_split.py`.
3. Copy the produced `casey_overdrive.glb` to `casey_hair_ears_hat.glb` and run `tools/casey/detach_saddle_bottle.py`.

The gag is presentation-only and local; it does not change movement speed, collisions, inventory, or the hit path. Verify with `tests/casey_overdrive_qa.gd` and `tests/casey_rope_action_qa.gd`.

The sprint bottle clears the pouch lip, then trails close to saddle height on a damped tether. The strike sweeps outside the shoulder on its return, and that curve is shared with the hit probe. Forelock, mane, and trailing clumps use different response times, so they settle after the body does.

The crown’s fore and nape tips have separate damped responses driven by Casey’s head movement and sprint. The scalp remains attached to his head. The front joints use narrower weight transitions along the actual creases, so the hoof and long leg sections hold their shape when he folds.

Nine larger locks have two articulated segments each. Their free points retain previous world-space positions, feel inertia, damping and gusts, and project back to fixed segment lengths; their roots follow Casey’s head. The playable walk uses the original separately baked `.res` clip rebased to the upgraded limb parents. The NPC still uses the original walk directly. The regression compares equivalent stock and rebuilt joint poses, measures both front-hoof sweeps in Main, and checks the loose hair tips move without pulling the roots.

## Articulated walk

The playable rig has separate skinned pastern and coffin joints below each fetlock, eight additional pivots total. The playable walk replaces the old leg rotation tracks with a four-beat horse walk. The hoof path is authored separately from the knee: the front carpus stays forward of the elbow-to-fetlock line as the hoof tucks back, while the hind hock points back and the cannon swings forward. The same rig and hoof skinning are used. Independent pastern and coffin tracks add load and toe roll. This is baked once, not per-frame terrain IK. The regular walk does not use the sprint’s front-leg buckle. NPC animation, movement and collision are unchanged.

After step 3 above, save a copy of the pre-hoof rig and run `python tools/casey/digital_joints.py casey_before_digits.glb casey_overdrive.glb`. The source and destination are local scratch paths. The full Main regression checks both bend signs, all four swing heights, and that the eight hoof pivots actually flex during the walk. It also covers the separate sprint.

Anatomical reference: [University of Minnesota College of Veterinary Medicine, thoracic limb dissection](https://vanat.ahc.umn.edu/ungDissect/Lab03/Lab03.html) and [Kentucky 4-H skeletal parts](https://afs.mgcafe.uky.edu/files/conformation_external_skeletal_parts_updated_2019.pdf).

Walking references: [Hodson et al., forelimb kinematics](https://pubmed.ncbi.nlm.nih.gov/10952376/) and [hindlimb kinematics](https://pubmed.ncbi.nlm.nih.gov/11191608/).

The pose pass also compares the visible model against Eadweard Muybridge's [plate 574, Hansel walking free](https://commons.wikimedia.org/wiki/File:Horse_Hansel_walking_side.gif). The swing now uses separate traced angular targets through breakover, tucked cannon, forward knee, and late extension, rather than deriving every airborne pose from the hoof path alone. The relaxed stride stays on the same four-beat timing. These are stylized retargeted poses, not motion capture; the faceplant sprint stays separate.

## Weighted back and neck, measured hoof contact

The playable rig splits its torso-to-head chain with weighted lumbar, withers and upper-neck pivots. The walk adds modest, offset torso and neck motion; the sprint distributes the original chin-skid shape across the spine. The NPC, collider, size, clothes, planted route, saddle bottle mesh, and input bindings are unchanged. The right fore sole gets a separate stance correction for its higher original bind pose rather than sharing the left-foot target. Native tests sample the actual imported skin under each of the four hooves through stance and swing, confirm mesh weights on all three axial joints, and separately exercise walking, sprinting, jumping, striking and swigging.

After regenerating the digital rig, copy it aside, then run `python tools/casey/axial_rig.py casey_before_axial.glb casey_overdrive.glb`. The generator rebinds local geometry to the new pivots while preserving embedded animation translations.

## Square stance rebuild

The right front bend could be seen with all animation disabled. The live model now uses the rebuilt neutral mesh: the foreleg contours and sole were reshaped without copying the striped texture, the limbs and rest pivots were levelled, and blend weights, materials and UVs are retained. The walk limits the tuck of both front knees; the exaggerated buckle is deliberate and remains sprint-only. Sprint markers were retargeted to the new sole positions. The front leg check measures each side through the full cycle; the two-player test also exercises original fall, swing, swig, and hair behavior.

To reproduce, run `python tools/casey/neutralize_square.py casey_before_square.glb casey_overdrive.glb` after the axial-rig step, keeping the input distinct from the output. Run `tests/casey_square_walk_bends_qa.gd` for matched left/right motion and `tests/casey_overdrive_qa.gd` for the full Main split-screen regression.

## Body mesh overhaul, first region

The right foreleg and hoof below the elbow are replacement geometry: a closed, bevelled hoof and continuous limb shell, reinspected in the square stance and walking from the right side. Its collar shares exactly the same weights as the body-side vertices. The chest-to-foreleg web now blends chest, upper arm and elbow rather than jumping sharply between two weights. The original four textures, signature props, nine clips, and gameplay inputs are preserved. Native Godot tests confirmed the heel/sole samples and both players' walk and sprint; a 24-pose strain sample found no collar gap above 1 mm and a large reduction in extreme armpit deformation. Neck/withers and protected body regions still need a separate pass; this is not a completed full-mesh replacement.

From the cleaned square rig, run `tools/casey/rebuild_right_foreleg.py`, then `tools/casey/remesh_casey_body.py` **without** `--refine`, then `tools/casey/compact_local_glb.py`, each with separate input and output GLBs. The unused refinement experiment increased strain and is not part of the shipped mesh.

## Coat reprojection and follow-through

The rebuilt right foreleg now uses a 256×512 coat/horn material baked from Casey’s original color texture, plus fine-grain normals and roughness. Upper-leg and hoof samples transfer the original colors without copying the red sock. The texture bake does not change silhouette, skin bind, remeshed collar, or gameplay physics. After rebuilding the limb, call `bake_casey_foreleg_surface.py` with three separate inputs: original square-rig GLB (texture reference), rebuilt foreleg GLB, and output path; pack the result as usual.

The normal walk matches swing endpoint velocity to stance and uses smooth monotone tangents between poses. Shoulder, forearm and toe release are staggered rather than moving as a block. The V5 comparison sampled 160 frames per cycle; the summed fore/aft stance/swing velocity jump fell 41%, with unchanged peak fore-knee fold and stance travel tolerance. The combined Main regression checks weighted sole contact and both local Casey players. During overdrive, the modeled pastern and hoof joints respond separately to loading, drag and release; the front toe target includes these bends. The hat/ears/tail update runs once per frame rather than once for each rear leg. The split-screen sprint, prop return, jump, strike and swig regression passed with the combined model and scripts. No device build or hardware check in this pass.

## Walk-to-run handoff

Casey’s regular run uses a faster, longer version of his own four-beat gait instead of switching to the unrelated stock cycle. Both clips share normalized hoof timing; crossing the run threshold now preserves the current beat and eases cadence instead of restarting the clip. His torso shifts over the loaded side, with delayed withers and neck motion and less whole-model turn/brake tilt. The stylized ground-only overdrive still drives the faceplant. Input, root movement, hit logic and the collider are unchanged.

Two-player Main QA sampled the actual skin through both walk and run and exercised two real speed-threshold switches. The worst phase jump was 0.039 cycle (including normal frame advance), max cadence change was 0.104 per physics tick, and the flat-floor sprint/recovery, jump and rope moves still passed. This is native desktop QA, not a new platform export or hardware test.

## Ground-matched stride and soft contact

Casey's playable walk and run use longer grounded sweeps and cadence calibrated in world space to his actual travel. Scapula and hip pivots carry some of the reach; the fore shoulder supports a straighter knee in mid-stance and has an eased rather than hard bend limit. Hoof swing joins the planted sweep with continuous first and second derivatives in the authored fore/aft target. The faceplant keeps its own procedural phase. No movement speed, jump, or collision settings changed.

`tests/casey_ground_stride_probe.gd` measures flat-floor planted-hoof movement in world space, outside toe-off and touchdown. At the tested walk and run inputs, average absolute fore/aft slip fell from approximately 1.86 to 0.09 m/s and 5.16 to 0.20 m/s respectively. This is a desktop Godot flat-floor sample, not a terrain/turn/LAN or hardware claim. The full Main regression separately checks the split-screen walk, run, and sprint. `casey_square_walk_bends_qa.gd` still checks that the normal walk does not use the sprint's exaggerated buckle.
