# Jadeite Mine — original three split ore deposits, host stone

Exact main baseline 3956d0bd1bb643872f349320e0f34c4d1bc0683c; source
scripts/jade_mine.gd 763bbb4a59ca01165a6717a71d9b5a676e93b53e and actual
scripts/jade_split_ore.gd aeca3e0678f4e37305905aea4cd5d50bc2b3f4a6.
Mats current ac1a89743ffe89be4ed4889c1c677b8b954d7aca. The adjacent
cave profiles already have procedural relief and higher detail option;
no global cave or shared resource changes.

The original LODE_STONE is a smooth sinuous color-only host matrix, carrying
recognizable green/gold emissive veins across actual split deposits.
Keep all original green vein placement, gold flecks and exact original
emission expression, local projection coordinates, separate real jade
fracture faces, original animated seeping amber strips, and 27 gemstone
instances. Replace only the visibly periodic stone matrix color with newer
authentic weathered stone (existing terrain-kit photo atlas), then add its
matching real normal map. The original stone palette is retained but the
old broad matrix sinusoids are subdued; the original precise veins remain.
Projection uses stable dominant geometric plane per actual facet, in local
metres at .68 repetitions/m; one matching color and one normal sample,
no costly whole-world triplanar change. Tangent frame recovered from
matching projected coordinates and actual view-position derivatives,
relief .58 suppresses at glossy source jade veins and fades at subpixel
distance. No geometry, collider, placement, travel, lighting, effects,
global shader, actor or additional render nodes. Local original host
material shared across exactly three actual authored deposits (radii 3.4,
2.6, 2.0m).

Actual source texture hashes previously verified byte-for-byte against main:
- assets/textures/cloud_dock_stone/headwall_albedo.webp 6c791a57412b69780d243d3463c04802c3cc6f98
- assets/textures/cloud_dock_stone/headwall_relief.webp 9bebfc4fd89a2d9578b07bfb3153f397750b44dd
No new assets or texture removals. Original masters retained.

Native Godot4.8 Compatibility llvmpipe final **34/34**. Scope: the exact
source three ore builders and original 27 actual crystal placements,
actual split and honey mesh generation, original sphere collision and
floor. All 18 mesh-array/instance/collider transform fingerprints exactly
identical. All three actual sphere top ray hits identical. Original
jade fracture face material remains actual native Mats.jadeite with normal;
seeping amber shader retains original animation. Native rendered handheld
material branch and same fingerprints. Original hall's four local lamps
with real source positions/colors/intensities and survey lamp, no extra test
floodlight. Before/after host-only camera 30,127 pixels >5 mean RGB difference
(5,388 >10), normal-only same camera 4,560 (>10 = 588), full close A/B 27,542
>5. Modest actual relief appropriate in dark green-lit scene, without
blanket high-frequency noise. Original angular mesh silhouette deliberately
unchanged. Opposite ore view verifies original source shape and jade split.

Repeat: tools/qa/build_jade_lode_material_review.py constructs isolated
native source fixture; source builder uses exact original/after lode shader +
actual boulder, floor, crystal, seam batch methods extracted from JadeMine,
and entire actual JadeSplitOre and current Mats scripts, original local hall
lights and coordinates. Compact scope omits surrounding wall/other mine
structures, separate honey pools, NPCs, actual travel/campaign. Images are
native actual ore-focused comparison, not a full mine screenshot or physical
device benchmark. Shader source branch was exercised on the native
Compatibility renderer and both quality modes; no Android GPU/FPS claim.
