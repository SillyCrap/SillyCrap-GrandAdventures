# Pom-Eye anatomy second pass (candidate)

Authentic source appearance unchanged: POSITION, NORMAL, TEXCOORD_0 and index accessor bytes SHA-256-identical to the current main runtime model; original owner 2048² PNG and geometry buffer remain unchanged. The candidate changes measured local skin weights/rest bone placement, not art, fur, eyes, geometry, texture, roster or world. Pom-Eye retains 19 named joints and all six original clip names. Lower rear tail curl was mistakenly weighted toward one same-color ear; actual side and rear coordinates establish the tail runs from x=-0.19 at its base towards x=-0.52 at the tip, and ears are in front. Tail segments, ear bases and front paws refitted to the actual source positions. Central muzzle and fore-fur no longer pull sharply between two opposing paws. Only affected area and immediate neighboring vertices smoothed. No facial re-modeling or new substitute art.

## Quantified result (17 samples per clip)

| Mode | Prior count of severe (>1.6× and >1cm physical edge stretch) | Candidate | >2cm prior→candidate |
|---|---:|---:|---:|
| attack | 386 | 135 | 133→14 |
| run | 195 | 4 | 32→1 |
| walk | 19 | 0 | 1→0 |

In 9-frame per-clip extrema, run >1.6× relative edge count 418→9, walk 48→0, idle 60→0, defeated 12→0, hit 145→5, attack 529→451. Peak attack relative short-edge stretch 8.07×→2.55×. Actual rendered attack and run pose inspected: owner original face and whiskers intact, attached paws move smoothly, rear tail independent of ears. No claim of final all-extreme animation polish: residual attack-region weight refinement still warranted.

Godot 4.8 fresh native import and external-vs-binary exact parity **50/50**, all current named clips move native Skeleton3D bones, original 2K texture, 179,657 triangles. Full assembled mountain, actual route/spawn and physical device/network remain untested. No release; no Main hook change. This is the quality correction only, independent of the separate live enemy hook candidate.

The reproducible second-pass anatomy tool and physical edge audit are kept under tools/asset_intake/snow_enemies. Run refine_anatomy_v2.py only with PomEye for this candidate, from staged packed Blender owners' derivative; the General branch in that tool is experimental and not part of this update. Pack the resulting PomEye_anatomy_v2.glb by selecting that input in the existing exact pack_external.py workflow. No private source links.
