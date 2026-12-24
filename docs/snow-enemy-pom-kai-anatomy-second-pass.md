# General Pom-Kai, Commander of the Swarm — anatomy second pass (candidate)

Authentic source geometry and texture unchanged: POSITION, NORMAL, TEXCOORD_0 and index accessor bytes are SHA-256-identical to the current main runtime model; original 2048² owner PNG and geometry buffer remain identical. The candidate changes fitted right hand/forearm/upper arm rest bones, measured local weights and the steady polearm carrying gait, not face, fur, armor, helmet, cape geometry or source style. 27 original named joints and six named animation clips remain. No alternate model or source art substitution. No Main hook, world, network or release changes.

The measured prior mesh areas included actual cape hem with foot/thigh/hip influence and the polearm blade with right-ear influence. The shaft centerline was measured on source-model point distributions; the shaft and blade are bound to the existing hand's staff child rather than bending with boot or ear joints. The cape side panel follows cape-specific controls; boot and garment influence are locally cleaned. The commander now carries his spear more steadily during the running/walking cycles by reducing only right upper-arm and forearm gait swing (same source hand and staff relationship) while body, opposite arm, legs, cape and tail keep their authored movement. Compared and selected candidate v3b; earlier v2/v4 localization experiments were rejected because of run regressions. Actual source-model perspective renders at both run extrema (frames 5 and 15) and attack midpoint reviewed: stable hands around polearm, shaft remains visually straight next to feet, cape silhouette and original asymmetric accessories kept. No universal collision or complete physical cloth sim certification.

## Quantified results (17 samples per clip)

| Mode | Prior count severe (>1.6× and >1cm physical edge stretch) | Candidate | >2cm prior→candidate |
|---|---:|---:|---:|
| attack | 508 | 227 | 189→79 |
| run | 24 | 5 | 0→0 |
| walk | 0 | 0 | 0→0 |

In 9-frame clip extrema, attack >1.6× count 745→374, run 98→60, walk 20→17, hit 13→11, defeated 5→3 and idle remains 0. Max attack relative stretch 6.10×→4.00× on short edges. Residual local cape/staff-transition and extreme attack stress remains documented, not called final animation polish. Actual chest, leg, head and tail motion retained.

Fresh Godot 4.8 native external-vs-binary **50/50**: original 179,809 triangles, 2K owner texture, all 27 named joints, actual mesh and weight parity, all six clips move real Skeleton3D bone transforms. Do not claim complete route, whole mountain, device or network tests: separate encounter fixture and live Main hook remain independently gated.

Reproduce from the packed source-derived model with tools/asset_intake/snow_enemies/refine_anatomy_v3.py (only PomKai for this candidate), then staff_gait_v3b.py, followed by v3b_strain_qa.py and v3b_pose_qa.py. Standard external glTF pack using the selected PomKai_anatomy_v3b.glb. Source archives and original art unchanged; no private source links.
