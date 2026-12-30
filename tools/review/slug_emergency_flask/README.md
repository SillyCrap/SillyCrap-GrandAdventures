# Super Slug: Hero's Emergency Honey Milk Flask

An original, purely cosmetic spare canteen with a sculpted flattened blue-green
enamel body, brass foot/rims/knurled lid, two short belt loops and stitched
leather harness, cream enamel badge, and raised lightning insignia. The
character's original Honey Milk bottle, gold belt, cape and shell remain
unchanged. No new physics, controls, buffs, animation, character model or
ownership changes.

Proposed existing wardrobe catalogue registration:
```gdscript
"cloud_dock_slug_emergency_milk_flask":{"character":"super_slug","slot":"waist","label":"Hero's Emergency Honey Milk Flask","vendor":"Pipkin","region":"Cloud Dock","price":4,"assets":["slug_cloud_dock_emergency_milk_flask.glb"],"fit":[["slug_cloud_dock_emergency_milk_flask.glb","pelvis",Vector3(-.19,.36,.295)]]}
```
Append ID to existing IDS. Existing same-slot ownership/equip rules apply; the
Jade Honey Charm remains available but not simultaneously equipped. Vendor and
region follow the existing Cloud Dock cosmetics and shop alias registry. No
catalogue file is included in the art-stage changes.

## Exact source and validation

Actual main asset and native source were checked again after capture:
- `assets/models/folk/super_slug.glb` acf0d55cc41ff5442ba1be76128117622c1450db (11,785,720 bytes, recovered with exact blob verification).
- `scripts/honey_slug.gd` 3cfaa8533cd3ed737f84f237bc2b9fa525cb6720.
- `scripts/cosmetic_wearable.gd` 1475fd06b496f3a63362e6ec4c17bed16be26bf6.
- `scripts/cosmetic_wardrobe.gd` 7d6ded88341bada138cac01c2f982db6efc28193.
- `scripts/shop_site_registry.gd` be846a1a2e4da8626ab9ed2a7130c88e49cac047.

Godot 4.8 native OpenGL compatibility fixture, using exact original
`HoneySlug.build(true)`, actual weighted rig, original `pose()` and actual
`CosmeticWearable.mount()`. Fixture-only adapter and catalogue row, no
replacement mesh/rig. 16/16 native checks, exit 0; single actual mesh, correct
pelvis rest attachment, pose motion follows weighted bone, clear removes
attachment. Four native standard materials have active non-flat tangent-space
normal maps. A/B identical camera and lighting with only normals disabled:
1,823 pixels differed by >2 RGB values, max channel difference 42.
Actual rest front/side/detail, walk, flex, dual flight-bank, and actual
milk swig images were reviewed; accessory remains visible, cape/shell/bottle
intact, no visually obvious major intersections in sampled frames. This is
scoped native actor/wardrobe review, not full gameplay, retail, LAN, physical
Android or exhaustive per-frame intersection testing.

Runtime GLB: 3,220 triangles, one mesh, four materials, embedded original
procedural texture maps. Packed editable Blender master preserves named component
meshes and images. Builder creates original materials and geometry. Render
captures are separately retained by the review worker, not runtime payload.

Fixture replay: copy exact native source model, HoneySlug, motion_ribbon,
how_fine and cosmetic_wearable into a small isolated project as indicated by
fixture paths; copy fixture-only adapter files to res://review and its
catalogue into res://scripts; remove .review suffixes. Copy proposed GLB into
res://assets/models/cosmetics. Import with Godot --headless --editor --import
--quit. Run the included native capture helper with a distinct Xorg display.
