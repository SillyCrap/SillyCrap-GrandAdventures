# Owner-supplied new cast and dimension assets — Dec 23

Owner-directed project checklist, native asset import pending. The user explicitly asked to add these characters and the progression decisions to the shared project notes. Original source filenames, not private share URLs, are recorded here. Original Meshy masters remain in the owner's main Drive/Dimension/Tarots folders. Do not access or import Archive.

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

Pom-Eye with General Pom-Kai = snow ambush enemies. Professor Chan/Doc and Marty = Rider–Waite information NPCs. Jade Chrono Talisman = capture-watch device; five Dimension beasts = capturable beasts, distinct from Tarot seals. Moldfang red panda = Tarot #1; distinct Dec 23 Serpent Queen = Tarot #2. Owner mentioned new mayor; three unnamed reference PNGs are present in root, but there is no separately named mayor mesh in the inspected direct folders. Identify the original reference or source before replacing placeholder. Original model archives are ZIP-format notwithstanding .obj suffix; import/rig/collision/animation and runtime implementation remain pending.


### Owner clarification — Dec 23 evening
The armadillo-like character is the Jade Valley mayor. Verified his actual owner illustration `1798046763446.png`: **Mayor Chuanshan — The Grumpy Mayor**, a pangolin-like figure with overlapping jade-flecked scales, black/gold official hat and tassels, fur-trimmed robes, jade staff/jewelry, papers, abacus, keys and locks. The original illustration is confirmed; no named 3D archive located in current direct folders/search. Keep generic Mayor Ping visibly provisional until real source is supplied and tested; do not present a substitute as his authentic model. Owner additionally said to import the new assets and label everything. Use clear stable distinct asset and gameplay IDs and human-readable source/model/mesh/material/texture/rig/bone/clip/role labels; preserve original masters and provenance; distinguish normal Medusa from Tarot #2, capture beasts from Tarot boss seals, and Pom-Eye from Commander Pom-Kai. Mark unrigged/untested source honestly, not animation-ready. Native tests before integration; no release.

### Verified intake progress · Dec 23 (evening)

- **ENEMY-SNOW-01 — Prototype verified, live placement pending:** Authentic Pom-Eye (`pom_eye`, 19 fitted controls) and General Pom-Kai (`general_pom_kai`, 27 fitted controls) are on main with separately named mesh/material/texture/rig/clip resources. 100 binary-parity, 48 standalone native, and 18 scoped pack checks passed; actual source-derived posed renders reviewed. These are initial rigs, not final deformation/facial certification. The live hook remains separate until assembled mountain route clearance and split-screen combat are tested. Online encounters remain intentionally disabled until synchronized. [Evidence and precise remaining defects](snow-enemy-source-and-pack-qa.md).
- **DIMENSION-CAPTURE-01 — Partial source intake:** Jade Chrono Talisman (`jade_chrono_talisman`), Niu Hu the Crushing Chasm (`niu_hu_crushing_chasm`), and Phantom Blizzard Fox (`phantom_blizzard_fox`) are static native assets on main, each with preserved original 2K texture and approximately 180K triangles. Native import/render passed 7/7 and 8/8 per asset. Capture watch attachment/plaque separation, beast rigs, attacks, player-specific capture and persistence remain open; three beast conversions remain in progress. [Current asset register and checks](CAPTURE_ASSET_INTAKE.md).
- **Mayor Chuanshan — Source pending:** Owner's authentic illustration is identified; 3D mesh not yet located. No substituted Mayor asset. Latest direct source-folder check found no newly uploaded archive.

- **MANSION-GUIDES-01 — Source intake verified:** `professor_chan_temporal_molter` (Doc) and `marty_mcfly_temporal_drifter` are separate authentic static native assets on main, each 180,000 triangles and original 2K color. Imported Godot reference parity confirmed for geometry, UVs, decoded pixels and actual OpenGL renders. Their individualized four-arm / four-wing anatomy, props, facial controls and live guide placements are not yet rigged or verified. [Source identity and gates](rider-waite-guide-asset-intake.md).
