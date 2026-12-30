# Super Slug: Hero's Backup Flight Anklets

An optional, goofy backup for a superhero who already flies. Independently
fitted open leather anklet straps, real rolled bronze rims, raised saddle
stitching, inset buckles, and small sculpted swept faux-metal wing fins.
No change to actual shoes/foot pads, cape, shell, milk bottle or hero rig.
The two existing waist and neck accessories independently remain equipped.

Proposed wardrobe row:
```gdscript
"cloud_dock_slug_backup_flight_anklets":{"character":"super_slug","slot":"feet","label":"Hero's Backup Flight Anklets","vendor":"Pipkin","region":"Cloud Dock","price":3,"assets":["slug_cloud_dock_flight_anklet_left.glb","slug_cloud_dock_flight_anklet_right.glb"],"fit":[["slug_cloud_dock_flight_anklet_left.glb","foot.L",Vector3(-.211,.091,.088)],["slug_cloud_dock_flight_anklet_right.glb","foot.R",Vector3(.062,.095,.153)]]}
```
Append ID. Separate asymmetric rest points and distinct radii were measured
from actual weighted foot geometry. No collider, stats, speed, input,
animation, flight, stock or seller logic changes. Existing exact Cloud
Dock Pipkin seller Chandlery (market plan), price 3.

## Native fit and material checks
Godot 4.8 Compatibility using actual exact `HoneySlug.build(true)`, original
weighted rig, original `pose()` and actual `CosmeticWearable.mount()`. Fixture
adapter with existing flask and medal IDs and proposed paired feet row.
44/44 assertions on final retake, exit 0:
- four actual attachment nodes for three independent wardrobe slots;
- two independently measured exact rest transforms and foot bones;
- each GLB one optimized mesh with five active non-flat normal materials;
- conservative transformed AABB corners stay above ground in actual native
  sampled grounded pose states: rest .07300m, walking .07274m, flex .07558m,
  actual milk swig .07509m (model height normalized 1m);
- actual weighted foot pose movement and both attachments survive all actions;
- previous flask stays pelvis-mounted, medal stays chest-mounted, clean removal.
- normal toggle identical camera, 10,525 pixels changed >2 channel levels,
  max channel difference 224.

Actual native captures rest front, side, feet detail, walk, flex, both
flight banks and milk swig were visually inspected. Native original foot
wraps/soles remain visible, no obvious major clipping in sampled frames.
Scope is native model/attachment review, no claim of exhaustive live pose
collision, full campaign, ENet, physical device or gameplay performance.

Each independently authored GLB: 3,452 triangles, one mesh, five original
embedded procedural PBR materials. Packed editable Blender masters preserve
named component meshes and image maps. Source builder regenerates both.

Exact current source checked:
- assets/models/folk/super_slug.glb acf0d55cc41ff5442ba1be76128117622c1450db
- scripts/honey_slug.gd 3cfaa8533cd3ed737f84f237bc2b9fa525cb6720
- scripts/cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- scripts/cosmetic_wardrobe.gd 85ed5af2d64e5e14b4bcdd5275b9ebe459ddaed5
- scripts/high_lake_market_plan.gd b645d57c81b17f2206a1d839ed4cd2c1e44aa33d
- prior flask GLB 7ac326716ce1b6241091bb3745e2eb234af46e26
- prior medal GLB 04812470ad0a151119d926a48512d09e856f5c79
Replay as per previous two native Slug reviews; exact original native model,
HoneySlug, motion_ribbon, how_fine, cosmetic_wearable, fixture-only catalogue
and adapter. Include four runtime GLBs (flask, medal, left/right anklets),
import with Godot editor then use provided Xorg capture helper. Capture
checksum list is final retake; preview contact sheet separately retained.
