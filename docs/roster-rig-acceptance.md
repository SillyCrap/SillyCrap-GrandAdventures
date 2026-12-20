# v0.4.0 character animation pass

**Release is a draft.** Integrate reviewed updates into main as they pass, but do not treat a single-character test or the earlier Casey stride commit as the release baseline. Report the final verified main revision to Jeff. No tag or build was created for this pass.

Follow [the rig-first workflow](WORK_CHECKLIST.md#character-rig-first-workflow) and [animal references](animal-movement-references.md). Start with neutral (square for quadrupeds, relaxed symmetrical stance for bipeds; mark intentional asymmetry). Repair the mesh or weights when evidence shows a defect. Preserve recognizable faces, costumes, detachable props, UVs, move timing and gameplay bounds. Do not remesh clean geometry just to check a box.

| Playable | Current evidence and remaining acceptance |
|---|---|
| Stiffles | Review goat rest and planted walk/turn/landing; preserve the charge, playful headbutt and ice clearance. |
| Larry | Review llama rest, gait and planted turns; preserve scarf, fart glide and the butt-scoot. |
| Carl | Planted kick, nose-first flip, spine curl and hind-first landing have prior two-seat coverage. Neutral, plain walk/run and bends still need their own acceptance. |
| Belton | Audit the intentionally upright boxing bull; verify glove, stance, steps and impact recovery. |
| Alf | Audit neutral and steps; preserve upright guitar, concert loop and calming action. |
| Casey | [Square neutral, foreleg and gait](casey-overdrive.md) plus [neck/withers seam repair](casey-neck-seam.md). Same-pose openings beyond 4 mm: 186 to 78. Native Main walked, jogged, jumped and ran Casey's faceplant and original bottle actions. Remaining: ambiguous withers seams and broader hindquarters/body mesh review. |
| Cheeks | Removed a baked sheet between the toes; each foot has its own skinning. Native right/left articulation and two-seat Main rally passed: ten original chicks reached their marks with cooldown/release and no input leak. Full gait overhaul still open; existing clips are preserved. |
| Walter | Cleaned the offset webbed soles and reweighted each independently. Built ground cycles on the resulting rig, with side-to-side weight transfer informed by [emperor-penguin gait measurements](https://www.nature.com/articles/35050167). Belly flop and flight remain exaggerated fantasy. See [Main stance QA](../tests/walter_stance_qa.gd) and [isolated flutter QA](../tests/walter_rebuilt_flight_qa.gd). Test turning and uneven snow and slopes separately. |
| Granny Ram | Audit the intentionally upright cane and bell silhouette; verify cane contact, horn brace and settle. |
| Ralph | Audit rest, articulated takeoff and footfall at gameplay speed; preserve his high first jump. |
| Gomez | Audit rest, low gait, climb and settle on the actual current mesh. |
| Chef Whiskers | Preserved the original Chef mesh and action clips. Baked a playable-only walk and run with planted paws and tail weight transfer. Weighted sole spread: walk about 107 to 10 mm, run 187 to 6 mm. [Main QA](../tests/chef_gait_qa.gd) passed two Chefs, walking, running, jumping and Honey Slap. NPC cat behavior unchanged. Test off level surfaces separately. |

## Rebuild the assets

- Walter: run `python tools/rig/rebuild_walter_feet.py assets/models/folk/walter.glb assets/models/folk/walter_playable.glb`; import the variant; run `godot --headless --script tools/rig/bake_walter_gaits.gd`. The original PNG/JPG content stays embedded. The stock penguin asset and flight clips remain intact.
- Cheeks: [scan cleanup source](../tools/rig/rebuild_cheeks_foot_skin.py) consumes the stock `6d9657a` binary, removes 31 scan-floor faces and repaints 394 foot-region vertices. Conditional source hash protects the authored face indices.
- Chef: `godot --headless --script tools/rig/bake_chef_gaits.gd` reads the original Chef and regenerates the playable-only clips.

For the release sweep run neutral and isolated bends, actual Main walk → fast gait → turn → stop → jump/land → signature, then two same-roster seats and distinct-character seats. Check that a fall shake is visual-only and signature effects do not leak to the other seat. Retest Windows and Android builds once generated. NPCs follow the playable pass, starting with bee wing articulation.
