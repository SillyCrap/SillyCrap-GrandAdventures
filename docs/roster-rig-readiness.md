# Roster rig readiness — initial audit, Dec 22/23

**Owner direction:** After the HD/holographic menu pass, improve the actual playable character poses, add anatomically appropriate joints, repair visibly damaged mesh and prepare for animation; keep distinct characters, gear and signature abilities. Claude owns world overhaul; Dot claims UI and roster. Source-only fixes go to main progressively. Preserve originals. This is a source inspection, not visual approval or finished rigging.

Native play uses specialized `casey_overdrive`, `cheeks_playable_airhorn` and `walter_playable` files rather than the base folk model. Rigid eyelid/brow/prop attachments or root bones may legitimately have zero direct skin weights; inspect actual animation and attachments before adding weights. UV seam vertices and split material vertices are not mesh breakage by themselves. No zero-area triangles detected at 1e-10 in the current GLBs; that does **not** establish topology or deformation quality.

| Actual playable | Bones | Vertices | Triangles | Skinned vertices | Initial concern |
|---|---:|---:|---:|---:|---:|---|
| Stiffles | 29 | 19594 | 23322 | 18448 | Existing 29-joint specialized rig; check muzzle, blinks, tongue/hooves, shoulder/hip deformation. |
| Larry | 28 | 34465 | 26960 | 31563 | Existing 28-joint rig; inspect scarf, mug, jaw, tongue, repaired fur/neck, hooves. |
| Carl | 14 | 10723 | 7943 | 10723 | 14-joint quadruped base lacks separate fetlocks, hooves and jaw; preserve existing custom four-hoof flip. |
| Belton | 17 | 9180 | 7795 | 9180 | 17-joint boxer; add wrist, hand/finger where visible, jaw, neck, ears and preserve planted stance. |
| Alf | 14 | 12597 | 8056 | 12597 | 14-joint quadruped base; hand/hoof control, fetlocks, jaw and signature upside-down guitar pose. |
| Casey | 75 | 13802 | 11699 | 13802 | 75-joint custom anatomy/hair/ears/hat rig; inspect existing specialized joints and loads rather than regenerate. |
| Cheeks | 16 | 22042 | 6960 | 22042 | 16-joint body; refine beak/jaw, wing or arm anatomy, foot/toes, chain/airhorn and Baby Cheeks jump. |
| Walter | 16 | 17241 | 18237 | 17241 | 16-joint body; proper flipper articulation, beak, eyes/glasses, feet and rapid kick signature. |
| Granny Ram | 15 | 11767 | 8475 | 11767 | 15-joint body; wrist, cane attachment, jaw, ears, hoof/foot and garment deformation. |
| Ralph | 15 | 9442 | 7922 | 9442 | 15-joint body; frog jaw, eyelids, fingers/webbing and hind-leg jump anatomy. |
| Gomez | 16 | 13631 | 8479 | 13631 | 16-joint body; jaw, ears, muzzle, fore/hind paws or hands, tail and gait. |
| Chef Whiskers | 16 | 23997 | 15653 | 23997 | 16-joint body; paws/digits, wrist, jaw, ears and chef movement. |
| Super Slug | 0 | 118196 | 99994 | 0 | Original posed OBJ; 0 skeletal joints. Current shader is limited first-pass motion, not a completed joint rig; add genuine torso, limbs, hands, fingers, feelers/eyes, jaw, cape/shell and bottle attachment while retaining source silhouette. |

Sequence: (1) rest pose and four-angle closeups, identify actual mesh defects; (2) anatomically place missing articulation/controls without disturbing existing animation bone names, preserve authored source shape/UVs; (3) paint smooth normalized weights and check high-strain elbow/knee/jaw/hoof/finger poses and garment collisions; (4) revalidate current signature moves, locomotion, 1–5 players, and earned unlocks. Mark a character complete only with actual motion visual/test evidence. Avoid wholesale re-rigging a working specialized character merely to increase bone count.
