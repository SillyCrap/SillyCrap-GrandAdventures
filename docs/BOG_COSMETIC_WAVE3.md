# Honey Bog cosmetics - third original wave
Six distinct actual character-fitted wearable shop entries (seven GLB model files); Belton and Cheeks each receive three different accessory categories. Previous wardrobe models untouched. No replacement of genuine hero meshes/skins/rigs, no copied assets, no fake catalogue entries. Character-specific and cosmetic only. Current owner rule: a single active retail checkout for each named location; HoneyPotExchange is the sole Bog checkout for these cosmetics, TeaStall remains social scenery with no checkout.

| Item ID | Eligible | Slot | GLB file in assets/models/cosmetics | Bone | Godot rest-model anchor X,Y,Z | Native triangles / surfaces |
|---|---|---|---|---|---|---|
| bog_mud_mitts | Belton | hands | belton_bog_mud_mitt_left.glb | front_hoof.L | (.016,.438,.448) | 4584 / 5 |
| same item second piece | Belton | hands | belton_bog_mud_mitt_right.glb | front_hoof.R | (.281,.443,.365) | 4584 / 5 |
| bog_champion_buckle | Belton | waist | belton_bog_champion_buckle.glb | hips | (.015,.342,.245) | 5776 / 5 |
| bog_horn_bells | Belton | head | belton_bog_horn_bells.glb | head | (0,.92,.33) | 4392 / 4 |
| bog_plume_clip | Cheeks | head | cheeks_bog_plume_clip.glb | head | (-.10,.985,.055) | 1622 / 5 |
| bog_marsh_medal | Cheeks | neck | cheeks_bog_marsh_medal.glb | chest | (.111,.335,.219) | 2332 / 4 |
| bog_rain_pack | Cheeks | back | cheeks_bog_rain_pack.glb | chest | (-.10,.395,-.359) | 4176 / 5 |

Belton actual weighted hoof bounds (Blender rest coordinates, X lateral, Y aft, Z up) were measured separately; dominant left vertices 327 with bbox (-.044,-.514,.38)..(.075,-.386,.519), right vertices289 (-.423 y forward, .238 x side, .38 z min)..(.322,-.313,.515). These are different shapes and positions; the two olive/brown mud mitts were fitted separately, not blindly mirrored. They have their own curved toe shells, open visible rolled cuffs, exaggerated little thumb patches, ochre stitches and small dirt speckles; independent cosmetic meshes, not the actual red combat gloves or their gameplay effect. The champion buckle is an additive emerald glazed crowned-frog gold trophy plaque worn on existing belt. The asymmetric gold bell horn rings are decorative, no collisions, no sound or combat changes. 
   
Cheeks uses actual playable-airhorn model. Soft green sprout/plume ornament clips atop existing red cap and doesn't replace it. Bronze marsh-service medal with water waves and stitched cloth ribbon sits offset from original CHEEKS necklace; shifted outward after preview to keep lettering readable. A compact curved green canvas field pack hangs above tail with a rolled yellow rain slicker and brown straps. Pack lowered 8.5cm and moved back 4.4cm after initial rear preview to clear hat brim and sit against body fluff. Authentic original megaphone/airhorn, cap, necklace remain. 
   
Actual Blender reference-pose preview Bog-Wearables-Wave3-Preview.jpg shows all concurrently equipped; front and rear Cheeks views. Native Godot 4.8 GLTFDocument import passed all seven final assets; each is one material-batched mesh, finite bounds, <16000 triangles, local origin zero. Total ~720KB, no external textures or dependencies. Reproducible standalone source tools/rig/author_bog_cosmetics_wave3.py; Blender 4.3.2. 
   
Runtime attach via bone global pose * inverse bone global rest * stated model anchor (+Z forward,+Y up, unit scale). Belton's cosmetic hand slots must stay separate from actual damage/powerups and should temporarily suppress cosmetic visual while combat gloves visibly occupy same hands if necessary. Animated fit across new Astra rigs, authority and saving, purchase logic and physical device performance remain runtime work; this isn't gameplay footage. No release.
