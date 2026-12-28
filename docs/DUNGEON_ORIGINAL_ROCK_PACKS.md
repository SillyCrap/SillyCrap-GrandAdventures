# Original owner-supplied rock and cave formation packs

Authentic source modules extracted from three exact user Drive project-pack archives, verified against the Drive SHA-256 (unchanged master source assets stay in owner's Drive). Source packs contain Meshy OBJ/MTL and 8192×8192 albedo PNG atlas, not a commercial PBR map stack. No license file was present; retain owner provenance and attribution notes, do not represent as publicly licensed. Source MTL only declares map_Kd. No fabricated roughness/normal texture; native material uses original geometry normals and restrained roughness .85, not a substituted procedural albedo.

| Original pack | Drive ID | SHA-256 |
|---|---|---|
| Bee Cave | 1m3BmDsA2YrBNU6gj91X7wq8jIvtM1Wsa | 1d37a34ec20cb94c85946a3b2cdf1a44c5a627224b4712889a59d7e13d221c42 |
| Cliff and Gorge Town | 1q3LlhvPc2fXr2i_yLH2eam1KnWRk9nuW | ae5d3c00fbb0dcda24f66f03c75a8a5f4c148c97a8039bdacc1751fa437d4c34 |
| Snowbound Village Terrain Set | 1JcLCnttkzMiN3KJ6MXtAAE1YzbTNkQFh | 4e631ce069421509351dad4e9dd8be2db1b67de191a7ae55f654600d50fcfbed |

The original master OBJ connected-component topology is captured in `DUNGEON_ORIGINAL_ROCK_MODULES.json`. Original component 0 from Bee Cave is actual hanging golden honey stalactite shelf; Cliff components 1/4/5/2 are pagoda attached rock, cliff-side wooden balcony on rock, stairs attached rock and rock winch. Snowbound IDs 1/5/24/13/16 are layered crags/curved snowy cliff. These are genuine source forms rather than generated generic walls. The existing game also has lower poly donors; preserve them for distant existing areas. Existing cave_rock.res has 46,000 triangles and overhang.res 34,000 triangles, distinct from the selected native normalized source-component derivatives. No existing donor overwritten.

## Two asset tiers
`assets/models/dungeons/original_rock_packs/<module>.gltf` is standard external glTF (original source triangles + indexed geometry, original UVs translated OBJ→glTF convention, source normals, exact component, centered at origin with largest dimension normalized 1m). Each references its pack's shared 4096² runtime texture derived from the preserved original 8192² original by Lanczos resize, 96-quality 4:4:4 JPEG. Source full 8K PNG and unchanged OBJ remain in exact source master archives; no duplicate atlas per mesh or synthetic PBR. Geometry buffer files separated into normal, valid external glTF vertex/index streams, not arbitrary split archives.

`<module>_runtime.gltf` is optional actual Blender decimated derivative, separate from full geometry. UV layer and same shared texture path retained. For repeated/remote cave walls choose these reduced files; selective close hero props may use exact full geometry. Never uniformly scale or multiply many full masters across every room. Per-device frame budgets unverified.

| Module | Original triangles (exact) | Reduced runtime triangles |
|---|---:|---:|
| bee_honey_overhang | 283626 | 42000 |
| cliff_pagoda_rock | 565684 | 75000 |
| cliff_rock_balcony | 249634 | 42000 |
| cliff_rock_stairs | 199908 | 35000 |
| cliff_rock_winch | 91046 | 30000 |
| snow_crag_a | 65614 | 16000 |
| snow_crag_b | 55510 | 15000 |
| snow_curved_cliff | 74012 | 18000 |
| snow_crag_c | 40270 | 14000 |
| snow_crag_d | 38758 | 14000 |

Native Godot 4.8 imported 10/10 exact and 10/10 reduced (native source triangle count, actual normalized bounds, normals/UV streams and 4096² shared albedo passed). Reduced shape bound size delta max .000682m, center max .000328m in normalized native space. Actual software-Mesa native capture compares 3 representative original vs lower geometry under same light/camera. This validates imported assets, not campaign placements, collider geometry or game hardware performance. Pure visual asset stage; each owning dungeon must fit modules beyond its verified walk surfaces and rerun physical route and portal QA.

## Regeneration
In a separate scratch directory preserve the three exact ZIPs and extracted directories named `original/<archive folder>`; retain all original source files and verify the hashes in this document and the originals manifest. `inventory.py <source.obj>` inventories source OBJ and stores indexed source arrays. `export_modules.py` extracts reviewed component IDs, preserves topology and exact UV mapping, generates 4K shared JPEG derivative and standard external glTF. `reduce_modules.py` uses headless Blender 4.3.2 Decimate Collapse and standard glTF exporter to derive optional reduced source modules without changing full geometry. Move its temporary `reduced/` folder out of the source stage; only final lower files and original shared JPEGs belong to production asset folder. The native QA and capture scripts have .review suffix to keep them outside the ordinary campaign. No source overwrites or automatic new room activation.
