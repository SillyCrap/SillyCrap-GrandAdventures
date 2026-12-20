# v0.4.0 character animation pass

**Release is a draft; do not tag it.** There is a separate mesh/neutral-pose gate after the first locomotion pass. Motion passing in Main does not mean the models are clean. Chef's original mesh kept his paw over his face when the arm joint was posed outward. Belton must keep his broad, square torso and squat boxer frame without the torso being pulled by a glove. Casey still has visible withers and upper-neck deformation. These are release-gate items, not art polish to hide with animation. No tag or build was created for this pass.

Follow [the rig-first workflow](WORK_CHECKLIST.md#character-rig-first-workflow) and [animal references](animal-movement-references.md). Start with neutral (square for quadrupeds, relaxed symmetrical stance for bipeds; mark intentional asymmetry). Repair the mesh or weights when evidence shows a defect. Preserve recognizable faces, costumes, detachable props, UVs, move timing and gameplay bounds. Do not remesh clean geometry just to check a box.

| Playable | Current evidence and remaining acceptance |
|---|---|
| Stiffles | Loaded-hoof lateral drift fell from about 70 mm to 4 mm on the native skinned probe. Main charge/jump and two independent seats passed; verify slopes and finishing deformations. |
| Larry | Same-side llama step timing. Native Main weighted pad error dropped from 251 to 8 mm; scarf, butt-scoot and fart glide retained. Left foreleg bend remains a mesh watchpoint. |
| Carl | Rebound four soles to their local fetlocks and added four-beat walk and diagonal fast gait; two-seat Main still passes the planted kick, flip and hind-first landing. See [contact probe](../tests/carl_contact_probe.gd). |
| Belton | Upright squared boxer; the walk/run phase no longer resets at the crossover. Both local mirrors passed. Repainted stray arm influence in the torso/muzzle: 107 to 2 stretched edges across four controlled arm bends. Native bound shape and texture unchanged. Belton’s inspection pose is a square boxer stance (not a T-pose): grounded hooves, level shoulders, bent elbows and cuffs forward. Verify the actual mesh in this stance. |
| Alf | Both normal and guitar-free skins now bend independently. The right hock moves its own hoof about 92 mm instead of 2 mm, with no opposite-foot movement. Main walk/run and guitar passed. |
| Casey | [Square neutral, foreleg and gait](casey-overdrive.md) plus [neck/withers seam repair](casey-neck-seam.md). Same-pose openings beyond 4 mm: 186 to 78. Native Main walked, jogged, jumped and ran Casey's faceplant and original bottle actions. [Withers and scalp follow-up](casey-withers-and-scalp.md) further reduces body splits and keeps loose locks separate. Remaining: ambiguous withers seams and broader hindquarters/body mesh review. |
| Cheeks | Removed a baked sheet between the toes; each foot has its own skinning. Native right/left articulation and two-seat Main rally passed: ten original chicks reached their marks with cooldown/release and no input leak. Full gait overhaul still open; existing clips are preserved. |
| Walter | Cleaned the offset webbed soles and reweighted each independently. Built ground cycles on the resulting rig, with side-to-side weight transfer informed by [emperor-penguin gait measurements](https://www.nature.com/articles/35050167). Belly flop and flight remain exaggerated fantasy. See [Main stance QA](../tests/walter_stance_qa.gd) and [isolated flutter QA](../tests/walter_rebuilt_flight_qa.gd). Test turning and uneven snow and slopes separately. |
| Granny Ram | Corrected the cross-weighted cane shaft; it follows the gripping arm, not the foot. Native Main two-seat shaft stretch fell from 43.3 mm to less than 0.01 mm. Check sleeve bend separately. |
| Ralph | Added a two-foot frog hop using existing limb joints. Native Pet gait, double jump and fall shake passed. A scoped lower-back rebind reduces stretched edges during right upper-arm/forearm bends from 11/4 to 4/3, without altering vertices, UV, or the existing clips. Raised-paw geometry and sleeve still need a complete neutral review. |
| Gomez | Added an alternating planted lope. Native Pet gait, jumps and fall shake passed. Neutral T-pose still needs close art review. |
| Chef Whiskers | Preserved the original Chef mesh and action clips. Baked a playable-only walk and run with planted paws and tail weight transfer. Weighted sole spread: walk about 107 to 10 mm, run 187 to 6 mm. [Main QA](../tests/chef_gait_qa.gd) passed two Chefs, walking, running, jumping and Honey Slap. NPC cat behavior unchanged. The original paw over the face is a mesh/weight blocker even though the gait passes. Inspect the actual paw, head and both sleeves in front and side after rebuild. |

## Mesh deformation gate

Use the [native neutral sheet](../tools/rig/roster_neutral_sheet.gd) and [isolated bend audit](../tools/rig/roster_deformation_audit.gd). The inspection rig attempts a T-pose for upright characters; it does not repose a baked mesh. A real pass requires feet on the reference floor, paws or wings physically clear of torso and face, and separate deformation of each joint. Quadrupeds use four level feet in a square stance. Belton also uses a square reference instead of a T-pose, but it is his upright boxer stance: two hoof plants, level shoulders, bent elbows and cuffs forward. Check front, side and three-quarter before retargeting the original clips.

Isolated bends flagged Casey's withers/neck, Belton's upper arms into the torso, Chef's face paw and left sleeve, Ralph's right sleeve, and Larry's left foreleg. Raw edge and seam scores are leads; verify each against the actual mesh, weights and separate cloth/groom parts. Revalidate the animation on the repaired mesh, not only the old gait fixture.

### Authoring fixes when a pose is baked into the sculpt

- A joint moving is not proof that the visible hand, wing or hoof moved. Identify the intended moving part on the actual sculpt, then check clean separation from the face, torso and other limbs in both directions.
- If adjacent shapes are fused, split at a credible seam and rebuild both exposed surfaces. When a clean opposite segment is a better donor, mirror only the necessary shape, correct winding, normals and weights, or reconnect the common sleeve with a new transition. Preserve intentional asymmetry (markings, Casey's sock, Belton’s square frame and boxing cuffs).
- Re-unwrap or locally repair the texture on new material surfaces. Reuse the original colors and material detail where possible, but check patches for stretched markings, blank caps, seams or reflections in side and three-quarter light. A painted-over attachment is not a geometry fix.
- Keep the source sculpt as a fallback and publish only after the moved parts, full silhouette, stance, baseline clips and signature moves work on the revised import.

## Rebuild the assets

- Walter: run `python tools/rig/rebuild_walter_feet.py assets/models/folk/walter.glb assets/models/folk/walter_playable.glb`; import the variant; run `godot --headless --script tools/rig/bake_walter_gaits.gd`. The original PNG/JPG content stays embedded. The stock penguin asset and flight clips remain intact.
- Cheeks: [scan cleanup source](../tools/rig/rebuild_cheeks_foot_skin.py) consumes the stock `6d9657a` binary, removes 31 scan-floor faces and repaints 394 foot-region vertices. Conditional source hash protects the authored face indices.
- Alf: [hind-skin source](../tools/rig/repaint_alf_hind_chain.py) and [guitar-free transfer](../tools/rig/repaint_alf_guitar_body.gd) require the original and repaired imports as noted in the scripts.
- Carl: the [gait baker](../tools/rig/bake_carl_gaits.gd) uses the same playable hoof rebind; the regular NPC maintains its original gait.
- Chef: `godot --headless --script tools/rig/bake_chef_gaits.gd` reads the original Chef and regenerates the playable-only clips.

For the release sweep run neutral and isolated bends, actual Main walk → fast gait → turn → stop → jump/land → signature, then two same-roster seats and distinct-character seats. Check that a fall shake is visual-only and signature effects do not leak to the other seat. Retest Windows and Android builds once generated. NPCs follow the playable pass, starting with bee wing articulation.
