# Playful cosmetic starters — asset authoring

Owner direction (Dec 27): make fun, useful-to-purchase *cosmetic-only* character accessories, with region/character specificity; examples balloon with floating string, helmet, squeaky boots. This is the first three designs, four asset files, not a claim to deliver all 260 eventual outfit entries.

## Actual original geometry

Original meshes and PBR materials are authored reproducibly by `tools/rig/author_playful_cosmetics.py` using Blender 4.3.2, with no imported external material. No existing hero model, skin, skeleton, stock animation, textures, or import cache changes. Modelled from measured native vertex positions and rest anchors (not the imported custom rig display shape's misleading bounding boxes). Each artifact is a single material-batched MeshInstance3D after Godot import except Walter’s second independently animated Rotor mesh. All materials are internal, with no external texture dependency. Smooth curved surfaces, carefully fitted silhouettes, brass/jade hardware, and readable enamel/rubber/latex finish at game distance, not generic block substitutes.

| Cosmetic | Original model path | Intended character / town art theme | Visual model triangles / surfaces |
|---|---|---|---|
| Lantern Party Balloon | `assets/models/cosmetics/lantern_party_balloon.glb` | Stiffles / Lantern Town. Glossy red pear-shaped balloon with honey-gold snowflake ornament, curved ivory tether and little green knot/brass anchor. | 6476 / 6 |
| Cloud Courier Helmet | `assets/models/cosmetics/walter_cloud_helmet.glb` | Walter / Cloud Dock. Midnight blue enamel dome with antique brass rivets, jade racing trim and pilot medallion, ivory propeller. Existing eyes, face, scarf and ear cap remain visible. | 7808 / 8 |
| Bog Squeak Boots (L, R) | `assets/models/cosmetics/ralph_squeak_boot_left.glb`, `assets/models/cosmetics/ralph_squeak_boot_right.glb` | Ralph / Honey Bog. Butter-yellow webbed-foot rubber overshoes, contrasting green cushioning/tread, brass detail and cute visible squeaker valves. Two bespoke asymmetric meshes, not mirrored blindly. | 4996 left, 5092 right / 5 each |

## Runtime fit contract

Blender source axes X lateral, Y aft (-Y forward), Z up. Exported Godot model axes X lateral, Y up, +Z forward. Specifically Blender `(x,y,z)` becomes Godot `(x,z,-y)`, so the characters face +Z. Assets use that rest model orientation, unit scale, with pivot translated to the indicated rest-model position. When moving with a bone, calculate `bone global pose * bone global rest inverse` (skeleton space) before applying the rest-model translation and original model transform. Do not assume Blender bone-local longitudinal axes are the same as body-model axes.

| Item | Native rest-model anchor in Godot coordinates | Suggested bone | Native local AABB position + size |
|---|---|---|---|
| Balloon | (0, .06, -.47) | hips (Stiffles) | (-.15,-.028,-.32) + (.546,1.453,.497861) |
| Helmet | (0, .66, 0) | head (Walter) | (-.2255,.223636,-.116) + (.440977,.313364,.419784) |
| Left boot | (-.16,.04,.02) | foot.L (Ralph) | (-.167784,-.039,-.323234) + (.275568,.165511,.343907) |
| Right boot | (.16,.04,.02) | foot.R (Ralph) | (-.069536,-.039,-.090294) + (.309072,.184511,.339049) |

Ralph's actual feet are not symmetrical in native rest mesh. Using native vertices with foot/toe weight sum >0.5, left support envelope in Blender was X[-.2961,-.0808], Y[-.00254,.28143], Z[0,.17571]; right X[.1387,.3778], Y[-.2351,.0225], Z[.0005,.1386]. Each boot has its own fitted lower sole and cuff profile. The revised cross-sections contained all sampled native rest foot/toe-weight-dominant vertices below the open cuff; initial visible toe tips were corrected before final export. Sole bottoms sit about .001 above the measured original ground; boot geometry is visual only and supplies no new collision, speed, attack, reach, or climbing capability. This is not a substitute for animated toe/step fit tests; future rig changes need rechecks.

Walter's native body height is 1m with actual head at .66; shell underside at .884 and upper assembly at 1.197. It is an open hollow visor-free cap, leaving the actual upper face visible. Its independently rotating child named Rotor has native rest attachment-local position (-.005,.503,.089) and spins about local Y; the shell stays still. Stiffles's dorsal rump skin around original Blender y+.47 has z≈.06; tether end is at that observed upper-back point rather than neck/bell. Balloon pivot at tether base; local bob/sway should be restrained so it does not pierce the head/bell. Do not make it a physical flying power-up.

## Evidence and limits

`godot --headless --path . --script res://tests/cosmetics_asset_import_qa.gd` uses native GLTFDocument direct file reading; checks all four assets import with actual material-backed batched scenes, triangle limits, finite positive bounds, and Walter’s independent Rotor transform at the exact pivot. Development fixture on Godot 4.8 returned clean pass for all four, with the AABBs above; an optional CLI absolute cosmetics directory selects staged files. This test does not exercise the wardrobe/shops, render on a physical device, or character animation.

Separate source-art studio preview uses actual unmodified game-source characters and exported asset meshes on their measured rest anchors, rendered in Blender. It verifies plausible neutral visual fit and original color/materials, not gameplay footage. Full runtime purchase and animation/footstep sound, multiplayer authority, save and platform performance require separate runtime tests. No release.
