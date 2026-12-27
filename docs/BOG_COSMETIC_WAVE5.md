# Honey Bog costumes - fifth original wave
Actual six unique selectable cosmetic items (seven GLBs) for Casey and Gomez. All sold at sole named Bog retail checkout HoneyPotExchange, not TeaStall; permanent buyer/character ownership, gold-only, no restock for buyer, not combat or traversal buffs. No direct character asset, rig, animation or texture changes. 
   
| Item ID | Eligible | Slot | GLB file in assets/models/cosmetics | Bone | Godot rest-model anchor X,Y,Z | Triangles / surfaces |
|---|---|---|---|---|---|---|
| bog_rubber_duck_hat | Casey | head | casey_bog_rubber_duck_hat.glb | casey_hat | (.025,.997,.38) | 4888 / 5 |
| bog_derby_pennant | Casey | waist | casey_bog_derby_pennant.glb | hips | (.205,.593,-.218) | 3346 / 5 |
| bog_mud_gaiters | Casey | feet | casey_bog_mud_gaiter_left.glb | hindfetlock.L | (-.091,.103,-.329) | 2748 / 5 |
| second piece of gaiter item | Casey | feet | casey_bog_mud_gaiter_right.glb | hindfetlock.R | (.105,.103,-.318) | 2748 / 5 |
| bog_firefly_hatlamp | Gomez | head | gomez_bog_firefly_hatlamp.glb | head | (.187,.894,.17) | 4344 / 4 |
| bog_detective_magnifier | Gomez | neck | gomez_bog_detective_magnifier.glb | chest | (-.133,.592,.140) | 2390 / 4 |
| bog_tackle_pouch | Gomez | waist | gomez_bog_tackle_pouch.glb | hips | (.224,.355,-.105) | 3144 / 6 |

Casey uses original casey_overdrive model, with actual detached cowboy hat, crown hair, separate saddle bottle and original rope untouched. The sculpted squeaky rubber duck perches on actual measured hat crown (native hat bbox Blender X[-.162,.148], Y[-.558,-.184], Z[.845,1.001]) and follows casey_hat, not a generic object at origin. The genuine cloth Derby swallowtail attaches to other saddle side (opposite original left jug), curved embroidery, golden bound seam, original packed PBR wool textures. Individually fitted lower hind-leg gaiters are distinct from original striped front leg wrap and do not obstruct hooves. Native fore/rear measured bounds confirm legs differ, so left/right meshes were independently sized/positioned to preserve anatomy. No extra footstep audio implied.
   
Gomez uses ordinary source gomez.glb, not any Tarot version. Small warm amber novelty firefly-resin jar clips onto his own hat band, miniature bronze cage and handle, decorative golden insects, no actual light or simulated insects; celadon magnifying glass is a clipped coat-lapel ornament and does not alter either hand or any cane behavior, as shown in reverse reference view. Waterproof tackle pouch hangs from side coat waist behind actual hand, with flap/piping, two closures and miniature red fishing float. Signature face, coat and hat entirely intact.
   
Native Godot 4.8 GLTFDocument import checked all seven files 7/7, all one material-batched mesh, finite bounds and local origin zero. PBR surface with albedo/roughness/normal on pennant confirmed. Original compact asset total ~1.3MB. Source tools/rig/author_bog_cosmetics_wave5.py reproducible headless Blender4.3.2. Studio actual source-character front/back (Casey) and opposing three-quarter (Gomez) renders, Bog-Wearables-Wave5-Preview.jpg, demonstrate concurrent neutral fits, not gameplay. Bone global pose * inverse bone global rest * specified rest-model anchor, +Y up/+Z forward/unit scale. Reconfirm animated fit after Astra updates. Runtime purchase/authority/persistence and hardware performance are separate integration tests, not claimed. No release.
