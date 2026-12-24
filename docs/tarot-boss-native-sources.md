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
