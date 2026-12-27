# Garage Sale signage — original 3D art

The owner wants a real garage-sale sign at the existing sellers of purchasable cosmetic outfit items; on a genuine Thief Cat stock theft, the existing wanted paper should blow in and stick onto **that same sign**. No new generic store or replacement poster design.

`assets/models/cosmetics/garage_sale_sign.glb` is original Blender-authored ornamental world art: carved/asymmetric cedar silhouette, weathered red painted face with actual raised cream lettering, brass fastening details, gold stripes and diamonds, short stabilizing feet and the **integrated** lower notice area. The letters are 3D, not a floating/UI text label. Owner requested extra tatter and real grooves after seeing the first preview. Revised irregular chipped physical contour, tapered drying-check relief, original cedar fiber and localized directional scored gouges, exposed wood where aged paint pulls away, and tarnished brass. Nine embedded original PBR maps (albedo, tangent normal, metallic/roughness for wood, red paint and brass) retain grain aligned to horizontal header and vertical posts/lower notice slats. Readable rich cream typography remains. Six material surfaces, one material-batched MeshInstance3D, 7352 triangles, ~2.5 MB GLB. No colliders or animation, and no world/character rig/import-cache edits. The open-source DejaVu system serif font is converted to mesh, not required at runtime. Running the source script directly rebuilds the sign from geometry and generated color textures:

```sh
blender -b --python tools/rig/author_garage_sale_sign.py -- /absolute/path/to/assets/models/cosmetics
```

## Spatial contract

Native Godot local axes: ground origin (0,0,0), +Y up, +Z front. AABB position (-.454264,.000063,-.105) + size (.908195,1.195885,.205) measured by Godot 4.8. The finished sign is about 91cm wide, 120cm tall and 20.5cm deep, intended to mount beside an existing seller unobtrusively and face the player route. Not a new shop, no interactivity by itself.

The lower notice area is part of the exact same 3D sign. An explicit child node `PosterMount` is native local position (0,.402,.071) with identity orientation. Mount the existing owner-uploaded art unchanged, using `scripts/thief_cat_wanted_notice.gd` and `assets/scenery/two_spoons/thief_cat_wanted.jpg`; call `.mount(sign, Vector3(0,.402,.071), 0.0, .335, seed, false)` or the equivalent relative to `PosterMount`. The original art is 3:4; width .335 → height .44667, clears the lower backing and upper Garage Sale lettering even at the requested crooked seven-degree settled tilt (rotated bounds about .387×.484m, same center). Use `add_board=false` because the sign itself already contains the wood. Animate the paper in and adhere there, authorized by the actual stock theft status; do not create a second standalone board or duplicate the texture in this GLB.

## Verification and preview

`godot --headless --path . --script res://tests/garage_sale_sign_import_qa.gd` (optional -- absolute sign GLB path) direct native GLTFDocument imports the actual model, confirms one mesh, triangles <13000, compact ground bounds, three actual material-backed albedo/normal/roughness sets, exact marker and seven-degree original-paper geometry room. Native Godot 4.8 passed all these checks. Actual authored artwork preview is Blender studio render; an additional studio mock of the unchanged original wanted sheet at 7 degrees demonstrates fit, not live gameplay or the blow-in animation. World location, physical access, active stock and co-op lifecycle integration are independent runtime tests.
