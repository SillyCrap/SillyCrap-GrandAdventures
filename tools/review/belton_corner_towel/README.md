# Belton: Retired Champion's Corner Towel

A short, original aged terry boxing towel folded over one shoulder, sewn
edge, frayed loops, faded crimson/gold trim, and actual raised stitched B
monogram. The authentic spiked collar, horns/cap, original champion belt,
forehooves, weighted tail and independent secondary body motion remain. This
is cosmetic only, not a boxing glove, power-up or stat, and does not replace
the original gear.

Proposed existing wardrobe registration:
```gdscript
"jade_belton_corner_towel":{"character":"belton","slot":"neck","label":"Retired Champion's Corner Towel","vendor":"Mittens McSpool","region":"Jade Valley","price":3,"assets":["belton_jade_corner_towel.glb"],"fit":[["belton_jade_corner_towel.glb","chest",Vector3(-.080,.64,.285)]]}
```
Append ID. Previously unused neck slot; existing six cosmetic items stay
unchanged. Established actual Mittens McSpool BootShop (Jade Valley).
No source character, body mesh, physics, animation or gameplay files edited.

## Native evidence
Godot 4.8 actual original Belton GLB, original weighted skin, actual native
eight authored action clips (act, air, crouch, fidget, idle, run, special,
walk), exact current native CastMaterials installer succeeded on current
real hide/coat resources and secondary spring driver. Fixture mirrors actual
Pet fit normalization and uses real CosmeticWearable.mount() with native
chest bone. 31/31 scoped checks exit 0:
- actual current coat/hide and weighted skeleton/secondary drivers mounted;
- exact chest attachment and rest-fit, one optimized mesh, four native
  active non-flat normal materials. Identical camera normal toggle changed
  1,298 pixels >2 channel levels, max channel difference 57.
- original idle/walk/run/guard/air/fidget/boxing windup-contact-recovery/
  special clips, actual chest attachment follows pose.
- existing real cosmetic Mud-Wrestling Mitts mounted on both independent
  actual hoof bones together with towel, actual original boxing clip
  retains all three mounts; original combat power-up priority unchanged,
  not a claim of real combat power-up playback in fixture.
- clean wearable removal.

Native rest front/side, detail, actual pose captures including cosmetic
mitts were visually inspected. Short towel hugs upper shoulder, original
metal collar and belt remain exposed, no obvious major clipping in sampled
poses. No exhaustive intersection, full gameplay, real ENet, device or
performance claim. Runtime GLB one mesh, 1,984 triangles, four original
embedded PBR materials; packed editable Blender master retains components
and image maps; builder regenerates original geometry and textures.

Exact current source:
- assets/models/folk/belton.glb e9daf54e9e5c922f4f582191098d6b49952f5322
- assets/models/folk/coat/belton_hide.res 0a9452b33913548cd55097e260326183e4309f43
- assets/models/folk/coat/belton_coat.res d6b85877abe1c1fc9ed8c4267ec9f3f7eaf5de7e
- scripts/pet.gd 8886c8ac69537e8fa34efcacda1d7a07418b455f
- scripts/visual/cast_material_motion.gd be2f1d08724bdc05df2533423b2094491d05bff1
- scripts/visual/belton_secondary_spring.gd 886895e5539597dbf40002057193bc1c2a755b54
- scripts/visual/belton_boxer_skin.gd b5697d48012b6e9a629e766ccdddff6f811a3e4b
- scripts/anime.gd 3cce36c138b14effff2f2796a3d0560e4e46381b
- scripts/visual/how_fine.gd 600e743e0b568f0dbeb5466fa2804c49a1a56433
- scripts/cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- scripts/cosmetic_wardrobe.gd f9617baff0067c4bbbc996910dddf294e1980a80
- existing mitt left 5547ba339efaf2a2c9ef918202588c9e9ab4e5ee
- existing mitt right ee9115156d6fd8236e8f8be2d1819ed719270a6f

Standalone replay uses exact native model/coat assets and source scripts
above, plus new towel and actual two mitt GLBs, fixture adapter/catalog
with .review suffixes removed. Import Godot project, run native capture
helper using distinct Xorg display. Native capture SHA list in review,
preview montage held separately. No runtime QA texture duplicated.
