# Chef Whiskers — Pocket Spice Rack

A new purely cosmetic waist accessory for the under-served Chef Whiskers. The curved waxed petrol cloth organizer carries three individually lathed ceramic spice vials: paprika, jade herbs and honey-colored spice. Distinct cork caps, miniature relief labels, old brass fittings, lined cradles, sewn edging and actual leather straps are sculpted rather than painted onto a box. The new belt takes the waist slot, so it replaces instead of overlapping the original Honey Apron; the independent existing tasting-spoon/head and soup-crock/back slots are unaffected. No new gameplay power, collider, voice, stats, model, texture, rig or animation changes to Chef.

| Field | Value |
|---|---|
| ID | lantern_pass_chef_spice_rack |
| Label | Chef's Pocket Spice Rack |
| Hero | cat_frantic |
| Slot | waist |
| Existing vendor | Auntie Ginger |
| Region | Lantern Pass |
| Price | 3 gold |
| Runtime | assets/models/cosmetics/chef_lantern_pass_spice_rack.glb |
| Bone | hips |
| Godot original rest-model anchor | Vector3(.024,.272,.312) |
| Indexed mesh | 7604 triangles; 8 material surfaces; 2,018,128 bytes |
| Editable source | tools/art/chef_spice_rack_source/chef_lantern_pass_spice_rack_master.blend |

The previous apron anchor (.024,.337,.312) was used as a measured initial fit, not guessed against an obsolete model. The actual source showed the forward paw overlapping the high initial rack, so the geometry bends around the measured torso contour and the final hips attachment is intentionally lower. Its back belt tips tuck into the coat, and the original paw rests just above it rather than the rack cutting through the paw/jars. Native front, opposing three-quarter, close detail, actual rebased walk/run, air, Honey Slap windup/contact/recovery, and special were visually reviewed. No major obstruction of the signature hand or jars in sampled poses; this is an original rigid bone-mounted accessory and not an exhaustive guarantee against all procedural/physics/future Astra poses.

Exact private current source model was recovered through authorized GitHub byte-range retrieval and verified:
- assets/models/folk/cat_frantic.glb Git blob `9bc453625f877f30099ed202eea0196bfa880440`, 6,188,992 bytes, SHA256 `0a2c2d9764aac0a1e9ee5b264cde351364a06800f4ffcd24a94dbd8939ac379e`.
- Production wearable source `1475fd06b496f3a63362e6ec4c17bed16be26bf6`.
- Actual current authored Chef walk `664b287beaf8b1f5b78f20b08100cdcedafd5376`, run `ed8dd12233da386154bed7338ea8b1bb6550ddf2`, Honey Slap move library `04b538860049c4d26bc38a75beb2234e6dfec061`, and production elbow-rebase helper `fe96312582313a0082596c6a03bac2e5ba9730b4`.
- Runtime gear GLB exact Git blob `ffc51fc035c66d36d1a7d366130647defeb7ad4e`.

Original Blender 4.3.2 source comprises separate editable modeled components plus independently packed deterministic 256px albedo, roughness and non-flat normal maps, no external images. Runtime is merged to a single indexed mesh with ordinary material surfaces. Godot 4.8 actual production mount in isolated native scene verified 18/18, actual rig and animation resource import, eight of eight surfaces with active color/roughness/normal maps, no collision nodes and correct finite pose attachment. Ten captured native frames plus a matching close-up with normal maps toggled off (1,044 whole-frame pixels changed by >5 in at least one RGB channel; JPEG comparison, not GPU performance metric). Native software OpenGL/llvmpipe fixture, only driver VSync unsupported warning. Scope does not claim full Main world, physics, platform performance, shop transaction or LAN testing.

Rebuild art: `blender -b --python tools/rig/author_chef_spice_rack.py -- .` from a clean authoring checkout. The `tools/review/chef_spice_rack_fit/` templates reproduce exact native isolated model and production wearable mount verification; copy the supplied .review templates into a disposable fixture as described in its README. Shared catalogue integration is intentionally not authored in this asset patch.
