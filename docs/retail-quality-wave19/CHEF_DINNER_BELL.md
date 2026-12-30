# Chef Whiskers — Ring for Seconds Dinner Bell

A miniature ceremonial dinner bell clipped to Chef's right coat lapel, purely as an outfit joke. Warm lathed brass with a hollow double-wall shell, rolled rim, actual interior clapper, small crossed fork-and-spoon relief, hand-stitched teal ribbon, formed spring lapel clip and aged metal fasteners. The bell does not make gameplay audio, alter combat, activate anything, or add a physics body. It occupies the existing unused neck slot, so can be equipped at the same time as the prior Pocket Spice Rack in the waist slot without replacing the original hat/coat, raised forepaw or other costume assets.

| Field | Value |
|---|---|
| ID | lantern_chef_dinner_bell |
| Label | Ring for Seconds Dinner Bell |
| Hero | cat_frantic |
| Slot | neck |
| Existing seller | Noodles |
| Region | Lantern Town |
| Price | 3 gold |
| Runtime | assets/models/cosmetics/chef_lantern_dinner_bell.glb |
| Bone | chest |
| Godot original rest-model anchor | Vector3(.175,.435,.205) |
| Indexed mesh | 3632 triangles; 5 material surfaces; 439,152 bytes |
| Editable source | tools/art/chef_dinner_bell_source/chef_lantern_dinner_bell_master.blend |

Exact current source was verified against current main and reused in the isolated native rig fixture: assets/models/folk/cat_frantic.glb Git blob `9bc453625f877f30099ed202eea0196bfa880440`, 6,188,992 bytes, SHA256 `0a2c2d9764aac0a1e9ee5b264cde351364a06800f4ffcd24a94dbd8939ac379e`. Actual production mount source `1475fd06b496f3a63362e6ec4c17bed16be26bf6`, native Chef walk `664b287beaf8b1f5b78f20b08100cdcedafd5376`, run `ed8dd12233da386154bed7338ea8b1bb6550ddf2`, Honey Slap move library `04b538860049c4d26bc38a75beb2234e6dfec061`, production elbow-rebase `fe96312582313a0082596c6a03bac2e5ba9730b4`. Actual prior Pocket Spice Rack source `ffc51fc035c66d36d1a7d366130647defeb7ad4e`, lower hips fit Vector3(.024,.272,.312), concurrently mounted by existing attachment code. Final new GLB exact blob `fba6e6fd4d4fd899c83dac3f4c06871d346e1a67`.

Measured actual chest surface gave the initial attachment; native captures revealed a high ribbon block close to Chef's jaw/whiskers, so this was replaced by a slender curved spring clip and lower fitting. The final bell and ribbon are clear of muzzle/whiskers in sampled neutral, locomotion, air and action states; raised paw may naturally occlude the ribbon from some viewpoints, but no major face/hand/rack obstruction was visible in those frames. This is a rigid bone-mounted cosmetic and not an exhaustive guarantee against every procedural or future pose.

Original Blender 4.3.2 editable master holds separate authored parts and individually packed deterministic 128px color, roughness and non-flat normal maps. Runtime is a single indexed mesh, five ordinary PBR surfaces, no collider or active effects. Native Godot 4.8 exact rig fixture checked 21/21, eight source animation snapshots including concurrent waist Rack, valid chest binding, 5/5 texture surfaces, plus 11 actual rendered views (front, three-quarter, close, lower clapper detail, walk, run, air, Honey Slap windup/contact/recovery, special). Identical native close-up with only normal maps toggled changed 4,762 RGB pixels by >5 in one channel (JPEG comparison, no performance claim). Only software display VSync warning. Full world, hardware, actual shop transaction and LAN not claimed by art scope.

Rebuild: `blender -b --python tools/rig/author_chef_dinner_bell.py -- .`. Native fitting templates in tools/review/chef_dinner_bell_fit reproduce the actual source fixture. Catalogue integration is intentionally not part of this art patch.
