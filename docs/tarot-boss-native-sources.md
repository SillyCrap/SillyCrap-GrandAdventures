# Tarot boss native source intake (Dec 23, 2026 CST)

Owner-supplied direct Tarots folder, not Archive. These are **two separate Tarot-dimension superboss appearances and source-motion trials**, not normal NPC replacement, world spawns, completed combat AI, or a release.

| ID | Tarot | Original asset label | Source triangles | Validated runtime triangles | Joint controls |
|---|---|---|---:|---:|---:|
| `tarot_01_spore_rot_moldfang` | #1 Spore Rot Alchemist | Moldfang the Red Panda | 3,201,664 | 179,830 | 32 |
| `tarot_02_venom_coil_serpent_queen` | #2 Venom Coil Medusa | Serpent Queen | 1,916,414 | 179,978 | 43 |

The real, ordinary Medusa remains untouched and is still the questkeeper. The independent catalog labels these as tarot_dimension_superboss. The #1 catalog entrance ID matches the chosen Honey Bog brewing spur, but is **not placed**. #2 entrance is intentionally blank. There is no invented #16 or boss for #0. The separately implemented Tarot chain scaffold persists per-seat activation/seal candidates but NPC/world/combat callbacks are not yet wired; no Honey Pot amount or reward claim has been implemented.

## Provenance and preservation
Original filenames:
- `Moldfang the Red Panda_Meshy_AI_2026-12-23_882e6b.obj` (ZIP, 136,252,344 bytes, SHA256 9864ae75a9f282369f5144b0f03a1fbd04493bcbe79dc31954cf53478f2c4d78)
- `Serpent Queen_Meshy_AI_2026-12-23_d596f6.obj` (ZIP, 83,945,340 bytes, SHA256 b35a618bcfec04cbec69eae22300772cc25b90509cb57bec918aeec2c6be7af7)

Master archive and constituents preserved separately; production uses native high-detail derivatives with original texel dimensions and byte-identical 2048×2048 original PNG. No additional PBR map supplied; do not label the albedo as a normal map. Runtime uses standard glTF JSON and native binary buffers exactly preserving Blender exporter buffer views, no runtime reconstruction. Lossless texture imports include mipmaps. Source OBJ SHA256:
- Moldfang 9a2e0667a7e4b0b12946aede7a7ab6448dba91805570b665e9cdd146fc805880
- Serpent Queen 37b2412a9f4126f939dc5d4c8cbb4b4f97ba4f6f791774c58f1e342108f19b56

Original PNG bytes SHA256 (equal to repository image):
- Moldfang 97288f8b9167effc4bbbacdc506cea855b844238f178b284354ac84ad2778a25
- Serpent Queen e5fa851a4f207861fa77cebe42ac09e27b8869d8a0e41a0af5c0a8c4e8410844

## Rig, motion and QA
Moldfang has a fitted asymmetrical body, jaw, ears, paired arm/leg chains, claw and tail controls, spore pack. Serpent Queen has a distinct coiled body, rising waist, jaw/tongue, arms and claws, six primary lateral snake heads plus side curls/top crown, raised tail tip. Not all individual finger/snake jaw movement is certified. No full ragdoll or attack damage/FX authored. Each includes a cyclic-endpoint Idle and two named character-specific motion previews based on owner's card art; future actor may set Idle looping explicitly. Eight normalized native skin influences retained, weighted adjacency smoothing in source mesh; source validation removed 169 Moldfang and 21 Serpent degenerate/invalid derivative faces only. All original master files unmodified.

QA: actual Godot 4.8 scoped native test **42/42**: stable roles, separate identities, absent 16, no #0 boss, exact native mesh counts, original texture dimensions/mipmaps, finite normalized eight skin influences and six actual animation clips that change skeletal pose. Compatibility renderer actual posed model screenshots visually reviewed. Scoped test:
```
godot --headless --path . -s res://tests/tarot_boss_native_qa.gd
```
The skin metrics include moderate preview frames at 1/2 and 1/3 of each action; not an exhaustive combat-deformation certification. Moldfang all idle/Brew samples show zero extensional edges >1.6×; Caustic preview sampled max 1.71× (three edges >1.6). Serpent idle/Gaze zero >1.6; Strike remains 15/177 edges >1.6 (worst 2.70×) in sampled poses. Do not intensify those clips until targeted weighting refinement. Distinct boss AI/portal settings, combat attacks, full traversal and source-appropriate finger/snake jaw rigs remain future work.

Source preparation in `tools/asset_pipeline/tarot_boss_import.py`, `tarot_boss_rig.py`, and `tarot_boss_externalize.py`: bounded position-grid prepass retaining source face UVs (.006 Moldfang/.005 Serpent), then Blender Collapse to 180k target and validate, fitted weighted skins, native export and externalization preserving every buffer span. Full original ZIP remains source-of-truth, not the runtime derivative. No change to normal Medusa or unrelated geometry.

## Localized Serpent Queen crossed-hand/jaw skin repair — follow-up

**Supersedes the initial Serpent Strike residual count above.** Source geometry and native render fidelity preserved precisely. Diagnosis: all 177 peak high-strain (>1.6× length, original edge >2mm) edges were localized to the neck/jaw/crossed-hand proximity. A broad reassignment introduced new strain and was rejected. The accepted three feathered geodesic passes, from actual welded-surface severe-edge seeds, modified **3,687 unique weight rows** only. Idle and Gaze remain zero >1.6 in sampled poses; Strike frame 22 now 0 (was 15), peak frame 14 now 3 (was 177). Peak max 2.702×→1.730×, final pass no newly severe edges. This is a 98.3% reduction in peak severe-edge count, not a certification of all possible poses. Do not remove the documented three residuals or arbitrarily increase motion amplitudes.

Exact native preservation checks: 85,960 vertices, 179,978 triangles, positions/edges/loop indices/UV byte hashes, exact original packed 2048² PNG, all 43 bones/rest matrices/parents, all 3 actions and keyframe handles unchanged. GLB document and exported standard glTF JSON are **identical**; only the four skin-specific buffer views JOINTS_0/1 and WEIGHTS_0/1 changed, within native buffers 00 and 01; normals, positions, indices, UVs, texture, animation and remaining buffer 02 unchanged. Native Godot 4.8 42/42 passed again; real Compatibility renderer same posed front view was reviewed side-by-side with previous candidate, no visible geometry loss.

Facial source audit: original 957,907-vertex OBJ and runtime 85,960-vertex mesh are both a single connected shell. Both red-eye regions in the original (5,104 and 5,226 vertices in inspected ROIs) share that shell, not discrete eyeballs. Do **not** invent standalone moving eyes or replace baked face art; a source-respecting UV mask/eyelid skin proposal needs separate validation. Existing main jaw/tongue and 6 primary lateral serpent head chains remain intact. Six visibly open lateral snake mouths offer possible carefully fitted lower-jaw controls after local hinge/teeth topology inspection; no detached jaw component exists, crown curls/closed mouths must not artificially split. No additional facial joints are claimed by this repair.

Reproduction from original editable native source with `tools/asset_pipeline/tarot_serpent_strike_weights.py`, three passes using source → pass1 → pass2 → final (args: SOURCE.blend OUTPUT_PREFIX radius inner iterations): .165/.040/72; .075/.014/48; .050/.014/48. [Measured metrics and exact preservation](tarot-boss-metrics/serpent-strike-weight-refinement.json). Original authentic source archive remains unmodified. No world, battle logic, reward or release change in this skin-only patch.
