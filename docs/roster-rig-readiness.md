# Roster rig readiness — initial audit, Dec 22/23

**Owner direction:** After the HD/holographic menu pass, improve the poses of **every character** (owner clarification Dec 22, 23:03 CST), not just playable characters, add anatomically appropriate joints, repair visibly damaged mesh and prepare for animation; keep distinct characters, gear and signature abilities. Claude owns world overhaul; Dot claims UI and roster. Source-only fixes go to main progressively. Preserve originals. This is a source inspection, not visual approval or finished rigging.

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

## Group 2: NPCs, bosses, non-playable creatures and rig variants (observed asset inventory)

Owner explicitly clarified **ALL characters**, not just 13. Initial asset survey covers 33 actual character/creature GLBs (13 playable and 20 additional forms; variants counted individually). Also inventory and visually inspect procedurally built creatures and physics assemblies used in-world; character count is not asserted exhaustive. Do not rerig decorative statues or distant baked scenery as if animate characters unless their live role requires it. Shared rig variants may share fixes but every actual gameplay variation must be checked separately. Keep high quality; never set a pass based only on bone count.

| Other live asset or variant | Bones | Vertices | Triangles | Skinned vertices | Next audit |
|---|---:|---:|---:|---:|---|
| NPC/variant badger | 15 | 13341 | 10204 | 13341 | Police/action stance, muzzle, hands and scoop/cart animation. |
| NPC/variant bear | 15 | 15597 | 11441 | 15597 | Boss stance, paws/fingers, weighted jaw/ears and combat range. |
| NPC/variant casey | 14 | 11766 | 7971 | 11766 | NPC base variant vs 75-joint playable rig; align only compatible improvements. |
| NPC/variant cat_honey | 16 | 23031 | 16072 | 23031 | Cat variant paws, ears, jaw, tail and independent NPC expressions. |
| NPC/variant cheeks | 16 | 10929 | 6834 | 10929 | Base child/leader variant, preserve squad moves. |
| NPC/variant chick | 16 | 11617 | 5995 | 11617 | Baby/squad chick: wing, beak, toes and flexible neck. |
| NPC/variant jui_herder | 16 | 22499 | 11974 | 22499 | Distinct herder silhouette, hand/gear and tail articulation. |
| NPC/variant medusa | 11 | 16299 | 11367 | 16299 | Snake coils, head/eye/jaw, individual serpent hair where present, arms/hands; preserve lore. |
| NPC/variant mountain_snail | 0 | 155654 | 99996 | 0 | Original owner asset; actual crawl/feelers, ground foot, shell and arm rig. |
| NPC/variant queenbee | 16 | 56353 | 38097 | 56353 | Existing 16-bone wings/loose legs/cape; inspect complete limbs, face, abdomen and cloth collision. |
| NPC/variant rat | 16 | 13598 | 8477 | 13598 | Natural hand/paw, tail segments, jaw/ear. |
| NPC/variant ratkid | 16 | 10512 | 5995 | 10512 | Portrait and play/repair motion, shorter limbs and real articulation. |
| NPC/variant walter | 16 | 17241 | 18237 | 17241 | Regular NPC penguin; flipper and foot/beak rig. |
| NPC/variant walter_mini | 0 | 1275 | 1196 | 0 | 0-joint low-density distant/rescue variant; close-up rescue may need a proper rig, keep intended distance fallback. |
| NPC/variant yak | 14 | 15281 | 8448 | 15281 | Quadruped hooves, fetlocks/chest/neck, jaw, tail. |
| Creature/variant mine_bee | 0 | 15017 | 8148 | 0 | Actual mine creature; wing pivots, body/face/legs and existing scripted motion. |
| Creature/variant stiffles_guru | 0 | 11263 | 8000 | 0 | Check live use first; if static sculpture, preserve as static. |
| Creature/variant turtle | 0 | 16006 | 10348 | 0 | Cave/giant turtle variations and actual animated use; head/neck, limbs and shell, not sky impostor. |
| Creature/variant dolphin_angelwing | 10 | 24097 | 16096 | 24097 | 10-joint flying mount; inspect jaw, eye, fins, fin/tail segments and wing folds. |
| Creature/variant dolphin_seraphic | 10 | 20396 | 16063 | 20396 | Same functional anatomy, separate ferry and animation tests. |

Additional named characters and procedural actors: inspect `npc.gd`, `town_ext.gd`, `sky_life.gd`, `props/flock.gd`, `props/mine_bee.gd`, `props/dolphin_ferry.gd`, pirate-cat captains, patrol wagons/police, Ralph frog villagers, Cheeks squads, bee residents, snow children and boos/monks. The same underlying rig can drive multiple local variants, but animation-specific integrity, attachments, ground contact, collisions and clipping need visual verification. Audit new Claude-added character assets on latest main before calling the all-character pass complete.
