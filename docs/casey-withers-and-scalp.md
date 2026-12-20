# Casey withers and scalp
Baseline: the existing repaired neck GLB (SHA-256 05e981048651b02ed7050c2ecd893b1aaacaf4c829654cc1f19f6628914cafcc). Updated playable GLB SHA-256 8ad08dbd3a0cfcf45cee510c405e5dc4adf0adcff9d7f8fc907c7e3e7602fd98. Reproduce with `python tools/casey/withers_repair.py <baseline-file> <candidate-file> .12`.

The body’s withers openings occurred at coincident UV corners on opposite, compatible sides of real geometric edges. Stitch just those skin vectors and gently ease immediate unambiguous adjacent corners. The upper-neck isolated bend mapped mainly to the head’s attached scalp-cap component, not the independently moving locks. Smooth the cap’s existing neck/chest/head distribution over its surface with a continuous Gaussian neighborhood, retaining existing minority fringe influences. All 35 independently connected groom components (776 vertices) remain bit-identical. Body and cap topology, normals, positions, UVs, texture images, joints/rests, gait clips, hat and bottle are unchanged. Only 9,175 bytes in the original two skin channels changed.

## Measurements
- Body withers ±25° bend: coincident openings greater than 4 mm fall 32 → 11 (both directions); the worst edge remains 2.25× at +25°, and the >1.6× edge count is 9 → 10. Scope is the seams, not a claim of no geometric stretch.
- Upper neck +25°: isolated cap edges >1.60× fall 101 → 1; whole rendered mesh in this probe 120 → 20. Upper-neck negative bend kept its previous cap outlier count (3).
- Native Godot 4.8 actual sprint (24 poses): >4 mm body seam openings 78 → 54, >8 mm 46 → 31. Count of edges >1.5× or >2× remains 621 / 161 respectively.
- Does not claim final perfection: 11 body seams still open in the extreme bend, and separate weather/terrain/platform/device play is outside this scope.
