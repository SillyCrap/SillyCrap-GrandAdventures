# Shadow-Wing Crane Xianhe — first native anatomical rig

**Status:** native source-preserving rig and two restrained motion previews. Not flight AI, gait, fully certified facial/leg animation, attack, capture behavior, placement, or release.

- Stable ID: `shadow_wing_crane_xianhe`, original static model unchanged at `assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/shadow_wing_crane_xianhe.gltf`.
- Rigged derivative: `assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_rig.gltf`. Its ordinary external glTF buffers retain native authored geometry, eight normalized skin influences, and animation bufferViews. The same original 2048×2048 PNG is referenced via `../shadow_wing_crane_xianhe_original_albedo.png`; byte SHA-256 be4589a1868b9b5823d4f4c875b023413fb3126c17c12d6bd10247c0eaa61d8d. No synthetic normal map, texture replacement, or duplicated albedo. The source archive and editable Blender master are preserved independently.
- 179,795 original-derived triangles unchanged, point+UV nearest parity both directions max 7.0753e-8, exact canonical triangle connectivity zero mismatches. Render vertex rows 250,738 static → 272,717 rigged due per-vertex attributes/skin splits. Distinct named native mesh/material, body, neck, wing and tail identity preserved.
- 45 fitted avian controls: nondeforming root plus pelvis/spine/chest, three S-neck joints, head, separate upper/lower beak, crest base/tip, nine controls per wing (scapula, upper, fore, wrist, claw, secondary and three primary-feather segments), actual asymmetrical hips/thighs/shins/feet/talons, three tail controls and two chest-strap controls. Native weight coverage >.08 for all 44 deforming joints. Bone anatomy mapped from front/side/top source projections; no generic biped, no artificially cut contiguous source skin.
- **Xianhe — Idle Watchful Breath**: neck, crest, chest, chest straps, tail and feather drift. **Xianhe — Wing and Feather Preview**: restrained independent feather and wing joint motion with small actual lower-beak movement; not yet full flight or facial certification. Limbs are rigged but this first scope does not certify foot contact/gait, toe-specific separation, or extreme animations.
- Initial wing preview had four measured edges >1.6 at peak. Local welded-only continuity repair (38 positions in first neighborhood, fixed geometry) yielded zero >1.6 in all nine samples per clip, Blender peak 1.160 on wing preview, 1.143 idle; source rest kept unchanged.

## Verification

Native Godot 4.8 clean import, actual mesh/skeleton/AnimationPlayer and 2K mipmapped source albedo: **31/31** headless / **33/33** rendered QA. Native 8 skin weights normalized max sum error .000107, neutral bind point error .00009472 model units (threshold .00025). Each of five fractional poses per clip measured 533,262 triangle-edge instances ≥.002 model units; 5,332,620 instances total, zero stretches >1.6 or compressions <.6, peak 1.1515 and min .7492. Actual surface motion max .07476 model units. Rendered both real poses in Godot Compatibility, visually compared to original static; source plume shape, beak, green claws, armor/straps and wings retained. This does not prove extreme-pose collision, world visibility, device capture, or performance.

```sh
godot --headless --path . --editor --import
godot --headless --path . --script tests/xianhe_rig_qa.gd -- shadow_wing_crane_xianhe
# Pass trailing render under an available local Godot graphical display.
```

Reproduction from previously validated derivative (not the massive original OBJ): use Blender 4.3.2 and the original staging root with `native/shadow_wing_crane_xianhe.glb` and `external_multi/shadow_wing_crane_xianhe_original_albedo.png`; outputs isolated in provided work directory, no overwrite of static source.

```sh
blender -b -t 2 --python tools/asset_intake/capture_xianhe/rig_xianhe.py -- shadow_wing_crane_xianhe <validated-source-staging-root> <rig-output-dir>
python tools/asset_intake/capture_xianhe/neutral_parity.py <static-glb> <rig-output-dir>/shadow_wing_crane_xianhe_rig.glb
python tools/asset_intake/capture_xianhe/externalize_xianhe.py <rig-glb> <rig-package-output-dir> <existing-original-albedo.png>
```

The externalization tool checks exact original PNG equality, references the static color file and proves each original rig bufferView byte-identical. Remaining work: deeper ankle/talon, jaw/face/crest/feather pose tests, full wing extension and collision, authentic gait/flying cycle and character-specific attack/capture mechanics only after owner-defined design and live world validation.
