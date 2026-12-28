# Historical: Lantern Town statue texture correction (superseded)

Owner clarified on Dec 28 that these were never intended as statues and requested removal. The three legacy placement calls, plinths, statue-only collisions and material override are removed from the runtime town builder. The earlier comparison below is retained only as historical evidence; its review scripts are available at main commit `3956d0bd1bb643872f349320e0f34c4d1bc0683c`, not current production guidance.

Exact baseline main 7a4d7827972bc2e8fc3f99fab6b5505e3441fbc6,
scripts/world/lantern_place.gd da4180f0758de71c258e5a8248efd9055eff71d6.
The two actual Gomez and Hero Belton monuments used
`Mats.painted("rock")` (the older very conspicuously striped/cliff-paint
texture, no normal) in a local triplanar material. The same texture remains
legitimate elsewhere; **do not delete it or its master**.

Only their one private sculpted-stone material now uses the newer authentic
headwall stone color and the matching true normal map, weathered roughness,
subtle relief .56, and real world-metre triplanar at 2.3 repeats per metre
without striping or scale distortion. Share one private material across
exactly three original visual statue models; never modify the source
PackedScene resource materials or ordinary actor/animation/rig. Existing
model, placement, source rotation/scales (two 1.6m Gomez at 262/282° and
2.2m Hero Belton at 20°), stop animation after parenting, actual collision
cylinder, plinth geometry, label and all other play logic unchanged. This
is a material correction, not a geometry/skin/fur overhaul.

Current exact main resource Git hashes verified against authorized local native
copies:
- assets/models/folk/gomez.glb 078df06011b56dbcce0129ce4eaa53e37e9df506
- assets/models/folk/belton.glb e9daf54e9e5c922f4f582191098d6b49952f5322
- assets/textures/cloud_dock_stone/headwall_albedo.webp 6c791a57412b69780d243d3463c04802c3cc6f98
- assets/textures/cloud_dock_stone/headwall_relief.webp 9bebfc4fd89a2d9578b07bfb3153f397750b44dd
- assets/textures/painted/rock.png e10dc08ae806732c8e2ac75027df1a1954c2e3b4 (older, preserved).
No new image/model bytes, no removals.

Native Godot 4.8 Compatibility **24/24**. All three actual imported current
GLBs had exact corresponding source model transforms, original native mesh
array fingerprints, skeleton rest and posed bones and production cylinder
fingerprints before/after. Existing animation stop authority unchanged after
actual parenting; none playing. Normal maps and actual new texture paths
verified. An independently instantiated ordinary Gomez retained his original
mesh materials, no stone override. Fully fixed-camera before/after images:
Gomez 89,191 pixels >5 mean RGB difference, Belton 52,120 >5. Native
same asset/new color, normal-only off/on: Gomez 3,185 pixels >5 (1,383 >10),
Belton 3,587 >5 (1,201 >10). Thus actual shading changes, not metadata only.
Preview is cropped native isolated model images, not invented game screenshot.

Repeat using build_lantern_statue_review.py, testing exact before/after
statue model attachment, material and animation-stop statements extracted
from actual source plus native current GLBs. Actual X/Z, turn, scales,
model elevation .74 and original cylinder dimensions retained; the fixture
uses neutral local Y=0 for grounds and omits the unrelated live plinth,
terrain and campaign. Source plinth, plaque, actual ground height and
physical collision logic unchanged; full Lantern Town, runtime actor
playtest and physical device performance are not certified here.

Hut/Great View audit: current StumpHouse and Lantern lookout use Claude's
advanced BuildingMaker/Shape assemblies and substantial shared weather
shader (procedural material relief, not a missing flat texture); changing it
universally would affect certified building assembly cache/dependencies.
No whole-map legacy removal or shared shader mutation in this focused pass.
