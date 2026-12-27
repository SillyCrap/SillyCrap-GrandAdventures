# Honey Bog cosmetics - second original wave
Four distinct actual character-fitted cosmetic models. This addendum is independent from first five finalized Bog models, which are unchanged. Larry now has three unique shop items; Ralph has four counting the earlier Squeak Boots. Stiffles already has three. Continue building real bespoke items for the other playable characters, not placeholder listings or recolored duplicates.

| Item ID | Eligible | Slot | GLB file in assets/models/cosmetics | Bone | Godot rest-model anchor (X,Y,Z) | Native triangles / surfaces |
|---|---|---|---|---|---|---|
| bog_reed_crown | Larry | head | larry_bog_reed_crown.glb | head | (-.066,.793,.51) | 5396 / 6 |
| bog_teaspoon_badge | Larry | neck | larry_bog_teaspoon_badge.glb | neck | (.184,-.055,.445) | 3376 / 4 |
| bog_shower_cap | Ralph | head | ralph_bog_shower_cap.glb | head | (.035,.944,.044) | 5680 / 4 |
| bog_pond_watch | Ralph | neck | ralph_bog_pond_watch.glb | chest | (.093,.552,.172) | 8540 / 4 |

Original meshes from Blender author's reproducible source tools/rig/author_bog_cosmetics_wave2.py. Real curved geometry, worn bronze, enamel, reeds, leather and glossy turquoise. Larry's braided straw reed crown has a small comical mosquito figurine with a projecting needle nose and mint-enamel wings; sized to sit between the actual ears and existing goggles. Brass oval tea spoon badge has amber tea drop inset and jade enamel. Ralph's rounded scalloped shower cap uses ribbed panels, tiny sewn imitation bubble beads and elastic edging, the front brim was raised another 2cm after initial fit preview to clear more of his spectacles. The brass pond watch has chain links, tiny frog clasp, engraved tick marks and fixed hands, clipped to the front outer lapel above pocket (no gesture-hand dependency). 
   
Native 4/4 GLTFDocument imports passed. One material-batched visual mesh per item, no collision or gameplay effect. All four files total under 600KB. Actual combined reference pose studio renders, Bog-Wearables-Wave2-Preview.jpg, show new items alongside first-wave kettle/parasol on unmodified source Larry/Ralph. Ralph's source rig/art and animation untouched while Astra works on him. Rest-model attachment is bone global pose * inverse bone global rest * specified rest-model anchor. +Y up, +Z forward, unit scale. Dynamic movement fit, physical device rendering, purchase pricing, save and LAN behavior are runtime responsibilities and not claimed here. Motion fit should be reevaluated after future Astra changes. No release.
