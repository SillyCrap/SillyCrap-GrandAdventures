# Capture assets: verified source intake
Scope: authentic original assets only. This is not implementation of capture functionality, quests, per-seat capture state, rigging, or attacks. Tarot beasts and Tarot sealing are separate from these five capturable beings. All source archives remain untouched in the owner's original collection (ZIP containers with OBJ, MTL and a baked original color image). No source file was substituted; no additional PBR maps or names were invented.

## Jade Chrono Talisman
The watch capture device is the original Meshy sculpt dated Dec 23. Imported as the authentic, static model; no moving hands, chain physics, targeting, or capture behavior. The visible identification plaque is present in the owner's sculpture and retained. It can be evaluated for independent separation during the rig/attachment pass.

- Stable ID: `jade_chrono_talisman`; role: `capture_device`
- Source archive: `Jade Chrono Talisman_Meshy_AI_2026-12-23_badfd6.obj`
- Source triangles: 2,236,446; high-detail runtime derivative: 180,000; original baked 2048×2048 PNG unchanged byte-for-byte.
- Native model: `res://assets/models/dimension_capture/device/jade_chrono_talisman.gltf`.
- Native scene labels: Jade Chrono Talisman — Authentic Model; Jade Chrono Talisman — Surface Mesh; Jade Chrono Talisman — Original Baked Surface; Jade Chrono Talisman — Original 2K Color.
- Geometry/material/accessor/UV bytes from the verified GLB preserved exactly in standard glTF external format; no custom runtime reconstruction. Original image SHA-256 matches source. Texture import keeps lossless quality and enables mipmaps.
- Original source model and high-detail GLB master are retained independently of game-ready resource packaging.
- Native Godot 4.8 clean import and instantiation: 7/7 checks. Software OpenGL rendered actual imported glTF: 8/8 checks, visual inspection passed. Original baked color remains present. No assertion about mobile performance or capture gameplay.
- Verify: `godot --headless --path . --editor --import`, then `godot --headless --path . --script tests/capture_device_intake_qa.gd -- jade_chrono_talisman`.

## Five remaining capturable creatures
Niu Hu the Crushing Chasm, Phantom Blizzard Fox, Thunderhorn Bellwraith, Tusker Boar Demon Fengxi, and Shadow-Wing Crane Xianhe. All original ZIP archives have been staged and hashed. Their stable IDs, exact source filenames, checksums, and pending native conversions are in `assets/models/dimension_capture/manifest.json`. A null runtime path explicitly means not imported/ready. Rigging, joint anatomy, idle/walk/facial animation and character-specific attacks remain pending. Preserve original textures/geometry, label independently, and do not attach capture or Tarot behavior prematurely. Any later captured creature and capture-item inventory is per-player, not globally shared.
