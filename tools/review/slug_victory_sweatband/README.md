# Super Slug: Hero's Victory Sweatband

An original soft folded terry sweatband with crimson cloth, ivory athletic
stripes and curved teal embroidered victory-V patch. The asymmetrical oval
cuff axis follows the measured native free right forearm (dominant weighted
arm/hand surface, elbow toward wrist). No hardware, stat bonus, gameplay
power, collision, animation change or replacement of original bottle.
Previous three independently equipped gear slots (flask, medal and paired
anklets), original shell, cape and real milk swig remain unchanged.

Proposed row:
```gdscript
"jade_slug_victory_sweatband":{"character":"super_slug","slot":"hands","label":"Hero's Victory Sweatband","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["slug_jade_victory_sweatband.glb"],"fit":[["slug_jade_victory_sweatband.glb","forearm.R",Vector3(.149,.380,.253)]]}
```
Append ID. Previously unused hands slot; existing genuine Mittens McSpool
Jade Valley BootShop seller; no new shop or prices changed.

## Actual native review
Godot 4.8 exact native original HoneySlug.build(true), weighted original
rig, actual native pose() and actual CosmeticWearable.mount(). Previous
exact released flask, medal and both anklet GLBs concurrently mounted.
25/25 scoped assertions, exit 0:
- five actual bone attachment nodes across four independently equipped slots;
- actual native free right forearm bone and exact authored rest fit;
- one optimized mesh, four native active non-flat tangent normal materials;
  same camera normal A/B changed 1,015 pixels >2 channel levels, max 16.
- actual native walk/flex and banked flight, original held milk swig; actual
  bottle bone remains, conservative sweatband AABB distance to native bottle
  bone during real swig .3993m. This is bone clearance, not exhaustive
  bottle surface collision measurement.
- attachments follow original animated bones; prior flask pelvis, medal
  chest, both anklet foot mounts survive actual actions; clean removal.
Actual front/right/detail, walk, flex, both flight banks and swig captures
reviewed. Sweatband visibly conforms to the upper free wrist while prior
three items, original held bottle, cape, shell and body remain unchanged.
No exhaustive per-frame mesh-intersection, full adventure, ENet, device
or performance claim.

Runtime one mesh, 1,756 triangles, four original embedded procedural PBR
materials. Packed editable Blender master preserves separate named geometry
and maps. Original native model/pose/physics/catalogue files untouched.

Exact main preimages:
- assets/models/folk/super_slug.glb acf0d55cc41ff5442ba1be76128117622c1450db
- scripts/honey_slug.gd 3cfaa8533cd3ed737f84f237bc2b9fa525cb6720
- scripts/cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- scripts/cosmetic_wardrobe.gd b40a09ca8ca4aa460a23ad06fa47ce04e4f8f164
- scripts/high_lake_market_plan.gd b645d57c81b17f2206a1d839ed4cd2c1e44aa33d
- previous flask GLB 7ac326716ce1b6241091bb3745e2eb234af46e26
- previous medal GLB 04812470ad0a151119d926a48512d09e856f5c79
- previous anklet left b7eaf47bf187b16bf854f577d669cbc4b48d93aa
- previous anklet right 370b8875ad73d67a921505b3b2de419f2782a790
Standalone replay as previous native Slug reviews: exact original model,
HoneySlug, motion_ribbon, how_fine, cosmetic_wearable; five runtime GLBs and
fixture-only adapter/catalog, remove .review suffix, import Godot and run
native capture on distinct Xorg display. Capture checksums here, contact
sheet separately retained.
