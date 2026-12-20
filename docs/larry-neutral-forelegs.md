# Larry foreleg proximal-weight repair
Production candidate is assets/models/larry.glb only. Source Git blob 4dd6662871e52de231051458b002ef523dd8e44b. No bone, mesh position, normal, UV, texture, glove/scarf, material or animation changes.

Cause: on a 10.7 mm edge well above the left knee, ~23.4% calf/hoof influence on one corner meets zero in a nearby 100%-torso corner. Both sides had the same leakage. Existing upper-leg drivers absorb that weight through a smooth proximal taper while the distal ankle and foot are held unchanged. The repair touched 627 FL and 682 FR body rows only. Exactly 11,426 bytes changed, all in original body primitive joint indices and weights.

Godot isolated +25° stress on an 8 mm minimum edge (count >1.60×; peak):
- Left calf 12 / 2.62× → 0 / 1.10×.
- Right calf 12 / 3.23× → 0 / 1.11×.
- Hind calf 3 / 1.78× and 4 / 1.97× unchanged; all 0 opened coincident pairs.
- Native transform, -25°: 3/2.30× → 0/1.33× left; 4/2.68× → 0/1.33× right.

The initial calf-only patch did not repair the separate upper-leg-to-torso boundary. In +25° artificial upper-joint tests that untouched boundary is still FL 93 edges over 1.60×, 7.58× peak; FR 89 edges, 9.81× peak. Validate how that one deforms in actual gait and action cycles before redesign. No exports/device tests/publication performed. See base-gait-final.log and forelegs-gait-final.log for paced pads, split-screen, butt-scoot and glide.


## Shoulder-to-chest follow-up

The old weights switch abruptly from nearly 100% swinging foreleg to nearly
100% chest on neighboring vertices. Repainted both shoulder attachments as
a soft transition through the armpit and chest centerline, keeping the leg
below the shoulder, the rest shape, bone pivots, face, scarf, materials and
original clips unchanged. The model itself was reweighted; no procedural
animation is hiding the deformation.

- Native imported mesh, ±25° shoulder test: from 320 edges stretching beyond
  1.60× across the four bends to 3. Peak edge stretch fell from 9.86× to
  1.76×. No coincident edges opened more than 4 mm in the new probes.
- Both calf bends retain the prior improvement (0 excessive edges).
- Run `tests/larry_shoulder_qa.gd` in Godot for the native skin check, and
  `tests/larry_gait_qa.gd` for the playable movement and ability check.
- The source operation is `tools/rig/repaint_larry_shoulders.py`; start with
  the GLB in `267f0b8a6f13226ce58000d27a4dfe7abc13b7cf` and use `.048 1.0`.
