# Tarot model intake — December 24

## Owner model/card labels

The owner has supplied original character masters for the following cards. The labels were reconciled against the matching authentic card art, not guessed from generic Arcana names. Original OBJ, MTL and diffuse textures remain unchanged in their authorized source collection. Do not substitute a base roster character for these corrupted alternate-dimension forms, or treat this intake as a live combat or quest activation.

| Card | Character name | State |
| --- | --- | --- |
| 4 | Tyrant Sergeant Cheeks | Source received |
| 5 | Larry the Llama (Tarot form) | Source received |
| 6 | Corrupted Carl | Source received |
| 7 | Cinder-Draught Casey | Source received |
| 8 | Blood-Mad Boxer Bear | Source received |
| 9 | Rot-Carapace Turtle | Source received |
| 12 | Dread-Chord Alpaca | Source received |
| 13 | Tyrant Belton the Bull | Source received |
| 14 | Iron-Horn Crone | Source received |
| 15 | The Stinky Mine Bees | Source received |
| 16 | Mayor Chuanshan / The Ruin | Native Blender rig and idle/walk authoring candidate verified; not installed |
| 17 | Dark Gomez the Wanderer | Source received |
| 18 | Feral Honey-Thief | Source received |

#10 The Volcanic Behemoth and #11 Walter's Cliff-Jumper have authentic card faces but no verified corresponding model source in the current intake; #19–24 and −1 also remain pending model-source verification. #0 is not a boss. Existing #1–3 rigs and sources are unchanged. #16 The Ruin card artwork is now supplied and no substitute is necessary. Art/catalog integration is a separate scoped change and this commit does not change progression, inventory, saves, or encounter eligibility.

**Important: the #16 model is corrupted Mayor Chuanshan, not the neutral ordinary Jade Valley Mayor.** Preserve the red eyes/horns, original scaled body, robe and carved jade staff. The normal story Mayor still needs its own authentic model; do not enroll the corrupted boss in the opening chapter or reactivate the story gate on this evidence.

## #16 first-pass native Blender rig

Status: **authoring candidate, not runtime installed**. Source model visually inspected before fitting. Native Blender 4.3.2 uses measured bounding box and explicit anatomical profile with 31 controls: root/pelvis/spine/chest/neck/head, articulated arms/hands/fingers, thighs/shins/feet/toes, robe controls and four articulated tail segments. The authoritative high-resolution source remains intact. Derivative: 270,000 triangles / 134,690 authored vertices; Blender glTF reimport sees 223,942 split vertices. The source original 2048×2048 diffuse texture remains byte-identical inside the export.

Native automatic bone heat weighting succeeded. Topology-aware smoothing and continuous cap of eight standard glTF influences achieved zero unweighted vertices, max normalization deviation 2.83e−7. Refined 26-pose native test showed zero sampled severe edge stretches (>2× original and >1cm growth), improving on the first pass's 31mm cloth/shoulder stretch. Identical first/last poses: exact displacement 0.0 for both clips. 30 FPS native Actions and unmuted NLA tracks exactly idle (1–60) and walk (1–30), in-place without forward root translation. Native Blender export and reimport both passed; project Godot import of this new eight-influence candidate remains pending.

**Unfinished**: the staff is disconnected in the original authoring pose and has its own rigid bone. It is static in these first-pass loops. Author a proper grip and hold/release animation before gameplay. Face/gesture/combat motion, actual full solid render and live Godot arena QA remain open. The included native verification preview is a UV-color point cloud, not a game screenshot or solid-render animation. No boss/ordinary NPC or cheat activation is changed.

Exact candidate output: `tarot_16_mayor_chuanshan_rigged.glb`, 26,390,328 bytes; SHA256 `0fbd8898679ad4ced2e77c54e07c269debb833a4ebbd0dd2e76c29a00877c6`; expected Git blob SHA1 `78b5d4551604ac58d1935942e8dfe91303ad26e4`. Candidate checkpoint saved privately for the owner. Binary transport failed; do not claim it is in runtime assets or downgrade it for transfer. When authorized binary transfer becomes available, copy the exact candidate or reproduce from the verified source and compare hash before placing at `assets/characters/tarot_16_mayor_chuanshan_rigged.glb`.

Reproduce on the specific owner-supplied unrigged model extracted outside the project:
```sh
blender --background --factory-startup --python tools/asset_authoring/tarot_16/rig_character.py -- --input /path/to/Meshy_AI_Mayor_Chuanshan_20261225_texture.obj --output /path/to/staging/tarot_16_mayor_chuanshan_rigged.glb
blender --background --factory-startup --python tools/asset_authoring/tarot_16/verify_mayor.py -- --asset /path/to/staging/tarot_16_mayor_chuanshan_rigged.glb --texture /path/to/Meshy_AI_Mayor_Chuanshan_20261225_texture.png --out /path/to/staging/mayor_pose_cloud.png
```

Use the rig script as an anatomy-specific native authoring example, not a blind template. No hand editing of bone, skin or key data in GLB/FBX/TSCN/TRES; no project .godot or .import files modified. No tag/release/build.
