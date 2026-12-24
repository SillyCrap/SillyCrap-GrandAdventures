# Narrator son – authentic source anatomy and motion

Owner-supplied form: **Narrator's son**, source alias **Xiao Bao the Feral Mountain Brat**. He shares the Daughter's identity and mannerisms, not a separate companion or playable roster slot. Normal tasks use the female form; dark alternate-dimension activities use the male form. The shared controller owns form routing, salute, actual shadow disappearance, giggle, dialogue and follow behavior. Do not clone or replace the Daughter's model as a shortcut.

## Source fidelity and import
- Original owner archive `narrators Son.obj` (actually ZIP), 87,498,597 bytes, SHA-256 `19cabdbe5844fd6a85717acee2c90ef9cc1512494ced2e718da54c95f310910d`, contains original OBJ/MTL and original PNG. Original supplied artwork `1798116619897.png` is a reference, not model texture.
- The original sculpt contains 2,054,868 triangles and is retained in the owner's source archive; the native playable derivative retains 219,960 triangles / 212,514 UV-separated render vertices, 106,804 welded source vertices; normalized 1.9015m tall.
- The original 2048×2048 PNG is byte-exact (SHA-256 `4b0f11fe2095627fd544cfb2fb20d95db0df6c081052e38581aacb902b5e3c0a`). Exact derivative positions, normals, UVs and triangle indices are shared unchanged by static and motion assets in four native buffers. Concatenated source buffers SHA-256 `b09ea852d2bb8b84d94cf1c4bcef6ec37bc6dfb55557ec6b96d650b3a368417f`.
- Runtime path `res://assets/models/characters/narrator_son/narrator_son_motion.gltf`; unskinned neutral source comparison `narrator_son.gltf`. The model's genuine hip pickaxe, crystals, pouches, rope, pack and hair have fitted controls; not the Daughter's staff.

## Fitted native anatomy
52 source-fitted bones, 51 weighted controls (root intentionally unweighted); true shoulders, elbow/forearm, wrist, differentiated digit and fingertip controls, pelvis, neck/head/jaw, thigh/knee/ankle/toe, gear and hair. Eight normalized influences per vertex. The neutral is the owner's source A/T pose, with arms lowered ~15°, preserved without artificially changing silhouettes. Shared giggle controls are named `spine`, `chest`, `upper_chest`, `neck`, `head`, `clavicle.L`, `clavicle.R`, and `jaw`. The sculpt already has a broad grin; there is **no additional smile blend shape** or fabricated blink in this derivative. Shared jaw and body giggle controls are genuinely fitted; individual source facial refinement remains future work.

## Matched motion semantics
| Native clip | Length | Description |
|---|---:|---|
| idle | 3.2s | shared relaxed attention/readiness beat |
| walk | 1.1s | grounded two-leg gait, source-specific shorter shin/thigh and hips; gear clearance |
| salute | 2.1s | shared raise/hold/lower timing, actual right wrist reaches brow |
| shadow_react | 1.35s | matching body reaction; shadow effect itself is controller-owned |

Authored walking contact displacement 0.71m per 58% of loop; shared root cycle distance 1.2241379m. Native actual left ankle moves 0.6013m between 0 and 0.55s (IK reaching bounds). Godot imported 41 animation tracks per role after pruning constant tracks.

## Validation and remaining caveats
- Godot 4.8 clean scoped import and native role QA 21/21: authenticated PNG/mesh/skeleton, 8 normalized influences (51 weighted controls, max error 0.00010685), genuine wrist movement to brow (+0.7198m from rest), substantive gait travel.
- Source mesh deformed using actual source weights and every third animation key for edge-strain QA. Two source-local geodesic relaxation passes cut severe >1cm edge incidences from the first candidate `idle 140 / walk 3699 / salute 3266 / shadow 2420` to `0 / 1 / 0 / 0`. Final remaining local walk incident and small short-edge ratios remain explicitly open. No claim that arbitrary extreme poses or every interpolated frame are flawless.
- Actual CPU source-deformed front, side and back pose snapshots were visually reviewed and preserved authentic clothing, tools, face and salute silhouette. The graphics display in the scoped machine was unavailable, so an actual rendered Godot video was not made in this scope; native data/playback tests are real and not a render substitute.
- Run scoped/native regression with `godot --headless --path . --script tests/narrator_son_native_qa.gd` after import. Full world integration, dark quest activation, physical device testing and individual face/lid animation are independent of this asset intake. No release created.
