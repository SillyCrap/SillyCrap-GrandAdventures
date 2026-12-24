# Rider–Waite dimensional guides: scoped first-pass idle rigs

**Status:** original-authored static model assets remain intact; new first-pass weighted idle variants verified in isolated Godot 4.8 with actual imported skeletal poses and render comparisons. They are staged assets, **not yet installed in Rider–Waite or live NPC behavior**. The full animation, facial and individual finger/claw/foot-toe detail passes, independent prop separation and collision-safe world traversal remain open. These models are NPC dimensional researchers, not playable characters or alternate boss replacements. Medusa's Tarot activation and the separate beast capture system have not changed.

## Native rig assets and anatomy

- `assets/models/folk/marty_mcfly_temporal_drifter_rigged.gltf`: 23 weighted skeletal controls: pelvis, spine, chest, neck, head; paired clavicles, upper arms, forearms, hands, thighs, shins and feet; paired upper and lower wing roots (four distinct wing controls). Authentic fly body, eyes, outfit and hands remain unchanged at rest.
- `assets/models/folk/professor_chan_temporal_molter_rigged.gltf`: 38 weighted controls: pelvis, abdomen, spine, chest, neck, head; two anatomically distinct raised upper-arm and two lower-arm chains (clavicle/arm/forearm/hand on each side); paired thighs, shins and feet, two folded wings, two coat tails, antennae with tips, scanner.R and scroll.L as original weighted prop child controls. The scanner and scroll remain in hand for the scoped idle. They are not yet separated rigid objects or capable of independent gameplay use.
- Each uses up to eight influence weights per vertex, exactly the original 180,000 native-derived triangles and existing verified static position, UV, index, normal and 2048×2048 original albedo buffers. No geometry, material, texture or silhouette substitution. Standard external glTF references shared source-derived buffers; only skin and idle buffers are new. Rig exporter normals differ only in float normalization roundoff (<1e-6), so the original verified normal buffers are used exactly.
- Each new idle AnimationPlayer clip is 4.041667 seconds, neutral at 0, 2.041667 and 4.041667 s. Moderate head/chest, antenna or wing and forearm motion is authored; there is no walk/run or lip-sync claim. Native NPC setup should make the idle loop only when the actual world integration occurs.

## Verification

Native Godot 4.8 OpenGL Compatibility in isolated project imported both authentic rigs and rendered the actual skinned mesh. `tests/rider_waite_guide_idle_qa.gd` checks native mesh, skin, bone names, AnimationPlayer and all weighted vertices/indices across nine sampled poses using Godot skeleton global transforms and skin bind poses. It renders RGB8 source/neutral and two moving frames, with strict neutral mean channel delta <0.15/255. Screenshots go to test user data, not source files.

| Guide | Native bone count | Influence slots | Neutral max displacement | Worst native stretch / compression | Severe (>1.6 or <0.6) edges | Neutral mean RGB delta /255 | Pose 1/3 changed pixels (RGB sum >6) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Marty | 23 | 8 | 0.000071 m | 1.144 / 0.874 | 0 | 0.0405 | 53,589 / 54,706 |
| Professor Chan | 38 | 8 | 0.000084 m | 1.161 / 0.836 | 0 | 0.0937 | 87,016 / 85,903 |

Blender evaluated nine source rig idle frames as well: Marty severe 0, range .866–1.147; Professor after removal of distal wing leg-weight leakage severe 0, range .820–1.195. Actual native neutral/posed renders reviewed visually; original face, clothing, small props and anatomical silhouette remain intact. This test is for modest authored idle poses; it does not certify larger motion extremes or other clips.

## Reproducibility and remaining integration

The owner-provided full original OBJ/MTL/PNG archives remain the authoritative untouched masters documented in `docs/rider-waite-guide-asset-intake.md`. The local source derivatives and editable first-pass Blender files are retained separately; repository stores exact runtime rig resources and source build scripts. The rig scripts assume cwd contains prepared `<stable_id>_editable.blend` generated from the exact owner OBJ using `tools/rig/rider_waite_guides/prepare_original_derivative.py`, not from a placeholder. Run Blender 4.3.2 in a bounded environment; direct original conversion may be memory intensive, while these existing derivative rig passes are lightweight. `externalize_rig.py` expects the static glTF and related byte-identical buffers in `staged_native/`, and exports standard rigged resources to `staged_rigged/`. Keep both source and rig variants; no custom runtime assembler.

Native QA commands in Godot 4.8 project:
```sh
godot --headless --path . --script tests/rider_waite_guide_idle_qa.gd -- marty_mcfly_temporal_drifter
godot --headless --path . --script tests/rider_waite_guide_idle_qa.gd -- professor_chan_temporal_molter
```
For native rendered comparisons run the same without `--headless` using Compatibility, 720×720. A full assembled-game route and actual NPC appearance/interaction/animation test remains required before either variant is installed at the mansion, as do specific wider limbs/wing tests, walking, facial articulation, fingers/claws, toes and independent prop separation. Preserve append-only stable NPC ordering and exact model IDs; no generic substitute.
