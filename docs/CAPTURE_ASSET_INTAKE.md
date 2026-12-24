# Capture assets: verified source intake
Scope: authentic original assets only. This is not implementation of capture functionality, quests, per-seat capture state, rigging, or attacks. Tarot beasts and Tarot sealing are separate from these five capturable beings. All source archives remain untouched in the owner's original collection (ZIP containers with OBJ, MTL and a baked original color image). No source file was substituted; no additional PBR maps or names were invented.

## Jade Chrono Talisman
The watch capture device is the original Meshy sculpt dated Dec 23. Imported as the authentic, static model; no moving hands, chain physics, targeting, or capture behavior. The visible identification plaque is present in the owner's sculpture and retained. The full authentic static master remains unchanged; separate exact equipped-watch and decorative-plaque resources are now verified, so a later equipped model does not need to carry a floating text tag.

- Stable ID: `jade_chrono_talisman`; role: `capture_device`
- Source archive: `Jade Chrono Talisman_Meshy_AI_2026-12-23_badfd6.obj`
- Source triangles: 2,236,446; high-detail runtime derivative: 180,000; original baked 2048×2048 PNG unchanged byte-for-byte.
- Native model: `res://assets/models/dimension_capture/device/jade_chrono_talisman.gltf`.
- Native scene labels: Jade Chrono Talisman — Authentic Model; Jade Chrono Talisman — Surface Mesh; Jade Chrono Talisman — Original Baked Surface; Jade Chrono Talisman — Original 2K Color.
- Geometry/material/accessor/UV bytes from the verified GLB preserved exactly in standard glTF external format; no custom runtime reconstruction. Original image SHA-256 matches source. Texture import keeps lossless quality and enables mipmaps.
- Original source model and high-detail GLB master are retained independently of game-ready resource packaging.
- Native Godot 4.8 clean import and instantiation: 7/7 checks. Software OpenGL rendered actual imported glTF: 8/8 checks, visual inspection passed. Original baked color remains present. No assertion about mobile performance or capture gameplay.
- Verify: `godot --headless --path . --editor --import`, then `godot --headless --path . --script tests/capture_device_intake_qa.gd -- jade_chrono_talisman`.

## Niu Hu the Crushing Chasm

The original rocky tiger-like creature with jadeite cracks, horns, claws and tail is imported as a static authentic model. Source faces 1,449,716; runtime 180,000; original 2048×2048 color texture retained byte-for-byte. The native model is `res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/niu_hu_crushing_chasm.gltf`. Labels are Niu Hu the Crushing Chasm — Authentic Model / Surface Mesh / Original Baked Surface / Original 2K Color. Clean native Godot 4.8 headless 7/7, actual software OpenGL render 8/8, and exact repo-path clean import 7/7; no rig, capture, attacks or gameplay claims. Verify: `godot --headless --path . --script tests/capture_beast_intake_qa.gd -- niu_hu_crushing_chasm`.

## Phantom Blizzard Fox

Authentic white-furred multi-tailed fox with original clothing, jewelry and snarling face, imported as a static sculpt. Source 2,674,416 triangles → 179,998; exact original 2048×2048 baked color retained. Native `res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/phantom_blizzard_fox.gltf`. Model, mesh, material and texture carry distinct Phantom Blizzard Fox labels. Fresh Godot headless 7/7, native rendered 8/8 with visual review, exact repo path 7/7. No rigging, tail physics, capture, attacks or gameplay claims. Verify: `godot --headless --path . --script tests/capture_beast_intake_qa.gd -- phantom_blizzard_fox`.

## Thunderhorn Bellwraith

Authentic ram-like beast with curved ram horns, bells, fur and original saddle. Source 3,455,080 triangles, intermediate 880,756 triangles with memory-bounded source-grid step 0.005 using `tools/asset_intake/snow_enemies/cluster.cpp`. Blender validation removed 174 invalid faces before exporting 179,826 valid runtime faces. Original 2048×2048 color retained byte-for-byte, and aligned standard glTF geometry buffers split at existing bufferView boundaries without changing accessors, UVs or material bytes. Native `res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/thunderhorn_bellwraith.gltf`. Fresh headless 7/7, native render 8/8 visually reviewed, exact repo path 7/7. Full original geometry retained separately; no claim on rig, capture gameplay, attacks, or bells movement. Verify: `godot --headless --path . --script tests/capture_beast_intake_qa.gd -- thunderhorn_bellwraith`.

## Tusker Boar Demon Fengxi

Authentic armored boar with green jade tusks, sculpted mane, armor and dangling chains. Source 3,384,756 triangles → 569,602 memory-bounded UV-preserving precluster (step 0.005) → 179,823 rendered triangles after 177 invalid faces removed by mesh validation. Native `res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/tusker_boar_demon_fengxi.gltf`. Exact original 2048×2048 color retained, standard split geometry buffers preserve byte parity. Headless Godot 7/7, native visible render 8/8, exact repo path 7/7. No rig, attack, capture or gameplay claim. Verify: `godot --headless --path . --script tests/capture_beast_intake_qa.gd -- tusker_boar_demon_fengxi`.

## Shadow-Wing Crane Xianhe

Authentic skeletal avian form with dark feathers, opened wings, crest, straps and jade claws. Source 3,323,564 triangles → 612,605 memory-bounded UV-preserving precluster (step 0.005) → 179,795 triangles after 205 invalid faces removed by Blender validation. Exact original 2048×2048 baked color and aligned geometry buffers preserved. Native `res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/shadow_wing_crane_xianhe.gltf`. Fresh headless Godot 7/7, native rendered 8/8, exact repo path 7/7. No rigging, feather physics, attack, capture or gameplay claim. Verify: `godot --headless --path . --script tests/capture_beast_intake_qa.gd -- shadow_wing_crane_xianhe`.

## All six native static models imported

All original ZIP archives have been staged and hashed; all six now have static, native-verified runtime assets. Their stable IDs, exact source filenames, original color and geometry checksums, model/mesh/material/texture labels and precise runtime paths are in `assets/models/dimension_capture/manifest.json`. All five beasts and the watch were visually reviewed in actual Godot. Static resources remain unrigged and unchanged; optional separately tested first-pass rigs are listed in `docs/CAPTURE_BEAST_RIG_QA.md`. Neither static nor rigged resources are gameplay-ready. A null runtime path in future entries means not imported/ready. Rigging, joint anatomy, idle/walk/facial animation and character-specific attacks remain pending. Preserve original textures/geometry, label independently, and do not attach capture or Tarot behavior prematurely. Any later captured creature and capture-item inventory is per-player, not globally shared.

### Exact equipped-watch / plaque separation
A welded position connectivity audit finds four disconnected source components. The plaque is a single isolated 4,042-triangle component fully below the real 0.06397-unit gap. The watch and other three components contain 175,958 triangles. Both exact subsets reconstitute all 180,000 source triangles with original position, normal and UV bytes unchanged; no slicing or new surfaces. The original static resource is untouched, and both derivatives reference the same verified original 2K PNG. The chain is fused into the main physical component; no artificial clock-hand or chain articulation was invented. 

- Equipped watch: `res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf`.
- Separate decorative label/plaque: `res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_plaque.gltf`.
- Godot 4.8 clean import 16/16, actual native rendered 19/19 (equipped, plaque and combined); exact complete native bounds parity and single shared source texture. Visual review confirms the equipped watch has no floating plaque and combined restores source shape. Verify `godot --headless --path . --script tests/device_component_qa.gd`.
- Reproducible physical component partition: `tools/asset_intake/capture_rigs/split_device_components.py`. No attachment to player, inventory behavior, capture mechanics, moving chain/clock hands or live world changes.
