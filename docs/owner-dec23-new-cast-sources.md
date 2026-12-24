# Owner-supplied new cast and dimension assets — Dec 23

Owner-directed project checklist; all twelve available original archives now have native verified asset imports. The user explicitly asked to add these characters and the progression decisions to the shared project notes. Original source filenames, not private share URLs, are recorded here. Original Meshy masters remain in the owner's main Drive/Dimension/Tarots folders. Do not access or import Archive.

- Pom-Eye_Meshy_AI_2026-12-23_e4a7be.obj
- General Pom-Kai, Commander of the Swarm_Meshy_AI_2026-12-23_33b2be.obj
- Jade Chrono Talisman_Meshy_AI_2026-12-23_badfd6.obj
- Niu Hu the Crushing Chasm_Meshy_AI_2026-12-23_6044e7.obj
- Phantom Blizzard Fox_Meshy_AI_2026-12-23_0d2faa.obj
- Thunderhorn Bellwraith_Meshy_AI_2026-12-23_199936.obj
- Tusker Boar Demon Fengxi_Meshy_AI_2026-12-23_27b80d.obj
- Shadow-Wing Crane Xianhe_Meshy_AI_2026-12-23_ed888c.obj
- Professor Chan the Temporal Molter_Meshy_AI_2026-12-23_135898.obj
- Marty McFly the Temporal Drifter_Meshy_AI_2026-12-23_f6ad84.obj
- Serpent Queen_Meshy_AI_2026-12-23_d596f6.obj
- Moldfang the Red Panda_Meshy_AI_2026-12-23_882e6b.obj

Pom-Eye with General Pom-Kai = snow ambush enemies. Professor Chan/Doc and Marty = Rider–Waite information NPCs. Jade Chrono Talisman = capture-watch device; five Dimension beasts = capturable beasts, distinct from Tarot seals. Moldfang red panda = Tarot #1; distinct Dec 23 Serpent Queen = Tarot #2. Owner mentioned new mayor; three unnamed reference PNGs are present in root, but there is no separately named mayor mesh in the inspected direct folders. Identify the original reference or source before replacing placeholder. Original model archives are ZIP-format notwithstanding .obj suffix; rigging, collision, animation and runtime implementation remain separate completion gates.


### Owner clarification — Dec 23 evening
The armadillo-like character is the Jade Valley mayor. Verified his actual owner illustration `1798046763446.png`: **Mayor Chuanshan — The Grumpy Mayor**, a pangolin-like figure with overlapping jade-flecked scales, black/gold official hat and tassels, fur-trimmed robes, jade staff/jewelry, papers, abacus, keys and locks. The original illustration is confirmed; no named 3D archive located in current direct folders/search. Keep generic Mayor Ping visibly provisional until real source is supplied and tested; do not present a substitute as his authentic model. Owner additionally said to import the new assets and label everything. Use clear stable distinct asset and gameplay IDs and human-readable source/model/mesh/material/texture/rig/bone/clip/role labels; preserve original masters and provenance; distinguish normal Medusa from Tarot #2, capture beasts from Tarot boss seals, and Pom-Eye from Commander Pom-Kai. Mark unrigged/untested source honestly, not animation-ready. Native tests before integration; no release.

### Verified intake progress · Dec 23 (evening)

- **ENEMY-SNOW-01 — Prototype verified, live placement pending:** Authentic Pom-Eye (`pom_eye`, 19 fitted controls) and General Pom-Kai (`general_pom_kai`, 27 fitted controls) are on main with separately named mesh/material/texture/rig/clip resources. 100 binary-parity, 48 standalone native, and 18 scoped pack checks passed; actual source-derived posed renders reviewed. These are initial rigs, not final deformation/facial certification. The live hook remains separate until assembled mountain route clearance and split-screen combat are tested. Online encounters remain intentionally disabled until synchronized. [Evidence and precise remaining defects](snow-enemy-source-and-pack-qa.md).
- **DIMENSION-CAPTURE-01 — All six source assets imported:** Jade Chrono Talisman (`jade_chrono_talisman`), Niu Hu (`niu_hu_crushing_chasm`), Phantom Blizzard Fox (`phantom_blizzard_fox`), Thunderhorn Bellwraith (`thunderhorn_bellwraith`), Tusker Boar Demon Fengxi (`tusker_boar_demon_fengxi`), Shadow-Wing Crane Xianhe (`shadow_wing_crane_xianhe`) each have distinct static native assets, original 2K albedo and approximately 180K runtime triangles. Every model passed 7/7 native import and 8/8 actual render checks. Rigging, attacks, device attachment/plaque separation, per-player capture and persistence remain open. [Current asset register and checks](CAPTURE_ASSET_INTAKE.md).
- **Mayor Chuanshan — Source pending:** Owner's authentic illustration is identified; 3D mesh not yet located. No substituted Mayor asset. Latest direct source-folder check found no newly uploaded archive.

- **MANSION-GUIDES-01 — Source intake verified:** `professor_chan_temporal_molter` (Doc) and `marty_mcfly_temporal_drifter` are separate authentic static native assets on main, each 180,000 triangles and original 2K color. Imported Godot reference parity confirmed for geometry, UVs, decoded pixels and actual OpenGL renders. Their individualized four-arm / four-wing anatomy, props, facial controls and live guide placements are not yet rigged or verified. [Source identity and gates](rider-waite-guide-asset-intake.md).

- **TAROT — First two boss sources imported:** `tarot_01_spore_rot_moldfang` (#1 Spore Rot Alchemist) and `tarot_02_venom_coil_serpent_queen` (#2 Venom Coil Medusa, separate from normal Medusa), with 32 and 43 fitted controls, six real preview clips, 42/42 native import checks; source textures retained. First-pass deformation limits, combat, activation, portal location and actual reward transactions remain open. [QA](tarot-boss-native-sources.md).
- **Pom-Eye second pass:** Source geometry and exact albedo unchanged; tail/ear and paw/muzzle leakage corrected. Physical attack edge extension >1cm 386→135; run 195→4; walk 19→0. 50/50 native parity passed. [Details](snow-enemy-pom-eye-anatomy-second-pass.md). Not a final facial or live world certification.

### Owner-approved mansion placement · Dec 23, 20:43 CST

Owner: “You can put doc and Marty in the mansion with the first tarot card floating around.” Actual placement of Professor Chan (Doc) and Marty McFly inside Rider–Waite is now approved. Use the latest first-pass mouth/fidget native derivatives (`professor_chan_temporal_molter_face_fidget.gltf`, `marty_mcfly_temporal_drifter_face_fidget.gltf`), preserve the distinct guide roles, avoid entrance/stair/route obstruction. Add authentic floating Tarot **#1 Spore Rot Alchemist** as the mansion-specific discoverable pickup. Acquisition must call the verified per-seat `Game.tarot_progression.find_first(slot, "rider_waite", Game)` authority, not globally distribute or auto-activate. Medusa still activates it, then first boss's Honey Bog brewing-side spur; no new unapproved boss tuning or reward amount. Native accessible-floor/route, two local player pickup/ownership, repeated pickup, save/reload and source role checks required. Full world and physical-device checks remain distinct. In progress: Dot guide placement and independent card pickup scope (coordinate against latest Claude terrain). No release.

- **All five capture-beast first-pass rigs verified on main:** Niu Hu 36, Phantom Fox 45, Thunderhorn 24, Fengxi 39, Xianhe 45 controls. Exact source textures/static variants preserved; restrained individualized native preview clips and original mesh/pose checks passed; full gait/face/capture/attack readiness remains open. [Source/rig evidence](CAPTURE_BEAST_RIG_QA.md). Equipped watch and genuine detached plaque are separately labeled native variants.
- **Doc & Marty:** 39 and 27 controls respectively in separate facial/fidget variants, source jaws/mandibles rather than fake eyelids; actual native posed checks passed, full gait remains open. [Face QA](rider-waite-guide-mouth-fidgets.md).
