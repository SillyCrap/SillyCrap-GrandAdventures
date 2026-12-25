# Tarot #17 — The Star Reversed: Dark Gomez the Wanderer
Status: corrupt Tarot candidate for framework/animation review, not live gameplay or replacement of ordinary Gomez. Source artwork labels “Clean: Cold Ashes Chill • Honey-High: Void Starlight Haze”. Combat, grip attachment, story progression and final acting remain pending.

## Original source provenance
Owner-provided Drive archive filename `Dark Gomez the Wanderer_Meshy_AI_2026-12-25_38a3e2.obj` (actually a ZIP), 47,335,207 bytes. SHA256 `c776a6f7b7a1e2e1363065c7ea22edebaeb4c8729fb7f25c1145793700165963`, matching Drive metadata. Source OBJ hash `41a8617dc28bd091317105b4d4528673e331ab09fa6655ca434e5396a13e7d30`. Original 2048×2048 PNG SHA256 `d10028a2014707d579b9cac34e2fc0f24cc141152cd89861ad0c8f72823f025f`. Exact source archive preserved in Drive; not changed.
Source 533,712 vertices and 1,067,636 triangles. Three disconnected original components: body 520,126 vertices/1,040,472 triangles, cane 5,941/11,878, decorative nameplate 7,645/15,286. Separate cane and presentation plaque are exported independently at original full geometry and original material, not embedded in the moving actor. Plaque is reference-only, and cane grip/attachment needs deliberate future animation placement. All three exports have byte-identical original embedded PNG.

## Rig derivative and native QA
Blender 4.3.2, OBJ source +Z forward, Y-up. Body derivative grounded to actual feet, UV-preserving decimation at 300,000 triangles. 149,890 vertices before glTF seam duplication, 206,139 on Blender and Godot native reimport. 52 fitted anatomical bones: spine/chest/neck/head, clavicles, upper/forearms and hands, 20 individual finger joints, ears, thighs/shins/feet/toes, coat panels, two scarf joints, four tail joints. Automatic weights succeeded with 0 missing; topology-aware 16-pass weighted diffusion and continuous top-8 influence normalization to smooth Meshy folds. No hand edits to GLB or engine imports.
30fps idle frames 1–60 and walk 1–30, in place, Bezier keys, independently named unmuted NLA tracks. Idle and walk endpoints exact, all 26 sampled deformed poses no severe stretch defined as >2× and >1cm absolute edge expansion. Short edges still vary (not a complete facial/cloth certification); floor contact sampled from 6.3mm below to 19.8mm above zero during walk; final planted-foot and cane-using gait polish remains pending.
Godot 4.8 direct GLTFDocument native scene load 23/23. Native 206,139 vertices with normalized 8-influence weights, zero missing, max error 9.16e-5; real Skeleton3D and AnimationPlayer, independently changing pelvis poses and matching loop endpoints. Three CPU-rendered textured pose reviews included (not point cloud); source coat, scarf, eyes and both hands visibly retained. No full game, physical GPU, gameplay, or runtime encounter certification.

## Reproduce
Unzip the exact Drive source into a sibling folder matching its included source dir. Run:
```
blender --background --factory-startup --python rig_character.py -- --input /path/to/Meshy_AI_Dark_Gomez_the_Wanderer_20261225_texture.obj --output /path/to/tarot_17_dark_gomez_rigged.glb
```
The exact verified input hash and dimensions are mandatory. Full master remains separate; omit `--triangles` for the verified 300K derivative. Native reimport test verifies actual pose/UV/weights/texture and prints metrics. Its relative path expects the archive's OBJ/PNG folder next to the parent of the output directory. Run from output directory:
```
blender --background --factory-startup --python verify_gomez.py
blender --background --factory-startup --python render_preview.py -- /absolute/path/to/output
godot --headless --path /absolute/path/to/output/native-qa -s verify.gd
```
The Godot test directly loads the GLB from the output folder; no game `.godot` or `.import` files are edited.

## Exact verified exports
- `tarot_17_dark_gomez_rigged.glb` SHA256 `a7274f657704b874b96d31f6127ececd8da0084b5e9dab63722fbd609109be73`
- `tarot_17_dark_gomez_rigged_cane.glb` SHA256 `36e17cf3359189bd252d9516efe8aa99dc49c760464d7165e2a4e48c750926c8`
- `tarot_17_dark_gomez_rigged_reference_plaque.glb` SHA256 `e3ccfad0af884dfe133650e604b2c9e2e4aef8762e646c867246675bb1ccfeb1`

## Persistent handoff
Exact candidate ZIP stored in owner's Library as `Tarot-17-Dark-Gomez-Candidate.zip` (32,309,482 bytes, SHA256 `588d808910278704ffeee6fbfeba1d646e45ed80c9eec335d29c204c7159e8a3`). CPU-rendered review also separately saved in the owner's Library. Binaries are not tracked here due connector limitations; copy only the checksum-confirmed actor to intended game asset folder after runtime approval, with cane separately and plaque reference-only. The production normal Gomez is untouched.
