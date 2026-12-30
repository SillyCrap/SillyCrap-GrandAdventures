# Super Slug: Hero's Medal for Trying

An entirely optional goofy participation award. Original sculpted bronze coin
with raised TRY lettering, leaf wreath, bright milled rim and dark recessed
patina; real folded two-tone woven ribbon with ivory edging, separate clasp
and suspension loop. Character's previous native gold belt, cape, shell,
held Honey Milk, and equipped emergency spare flask remain intact.

Proposed catalogue row:
```gdscript
"wind_bell_slug_try_medal":{"character":"super_slug","slot":"neck","label":"Hero's Medal for Trying","vendor":"Copper Nose","region":"Wind-Bell Fortress","price":3,"assets":["slug_wind_bell_try_medal.glb"],"fit":[["slug_wind_bell_try_medal.glb","chest",Vector3(-.015,.57,.275)]]}
```
Append ID to existing IDS. This is its distinct previously unused neck slot;
the existing waist Flask remains independently equipped. No new stats, skills,
physics, collisions, animation, body or shop logic. The actual Wind-Bell
Fortress resident Copper Nose has the existing `sell` routine at local
Vector2(34,1.8) with ordinary market_bells stock; Cloud Cream Mei is scenic
and explicitly says Copper Nose runs the counter. Existing seller alias and
stock rules remain unchanged.

## Native visual evidence (Godot 4.8)
Exact original `HoneySlug.build(true)`, `pose()`, weighted rig,
`CosmeticWearable.mount()` and previously released flask GLB. Fixture-only
adapter and intended medal row. 23/23 scoped assertions exit 0:
- real chest bone and rest-model fit, concurrent real pelvis-mounted flask;
- one optimized mesh, six native StandardMaterial3D surfaces,
  all with enabled non-flat tangent normals;
- attachment follows original native procedural pose, both survive actions,
  clean removal. Native identical-camera normal toggle changed 1,979 pixels
  by >2 channel levels; max channel delta 109.
Actual rest front, side, chest detail, walk, flex, flight both banks and
milk swig captures visually inspected; raised lettering readable in close view.
No obvious major intersections in the sampled frames; some natural partial
occlusion during poses is expected. No claims for exhaustive animated mesh
collision, full campaign/real LAN/Android or performance.

Original runtime GLB is 3,410 triangles, one mesh, six embedded PBR materials;
editable packed Blender master preserves component meshes and source maps.
No source character model changes.
Exact source preimages verified on main:
- assets/models/folk/super_slug.glb acf0d55cc41ff5442ba1be76128117622c1450db.
- scripts/honey_slug.gd 3cfaa8533cd3ed737f84f237bc2b9fa525cb6720.
- scripts/cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6.
- scripts/cosmetic_wardrobe.gd 65cfa97b78be7eb798d70b883f4fbe71c68d71e0.
- scripts/shop_site_registry.gd be846a1a2e4da8626ab9ed2a7130c88e49cac047.
- scripts/wind_bell_fortress.gd e0ef97fcf9c7408eca5ea9aebd868d3460c6882f.
- assets/models/cosmetics/slug_cloud_dock_emergency_milk_flask.glb
  7ac326716ce1b6241091bb3745e2eb234af46e26.
Replay scoped fixture as in wave18 Slug source review: exact original native
hero, motion_ribbon, how_fine, actual cosmetic_wearable, game adapter and
fixture catalogue. Copy both GLBs, remove .review suffixes, import project
and use native capture helper with a distinct Xorg display. The actual
captures are held separately, checksum list in review.
