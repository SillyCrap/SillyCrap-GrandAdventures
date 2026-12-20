# Casey: neck/withers UV seam movement
Production coat baseline: checker build SHA-256 b43473e46309a35e73f6e2ec7917103867ae032010cb8a0b70f63f4b10b36274. Candidate glTF SHA-256 05e981048651b02ed7050c2ecd893b1aaacaf4c829654cc1f19f6628914cafcc (1,943,828 bytes).

The physical body vertices had several identical position/normal copies at intended UV chart edges but different skin weights. When Casey folded his neck, these copies moved apart. Preserve UV splits and weld only the effective skin weights of corners certified by a shared, two-face geometric edge, similar normals and the existing neck joint family. The patch covers 82 seam groups and 280 body corners. Detached groom cards and rigid hat/bottle primitives remain untouched.

The fitted shared weights then minimize measured stretch and compression of adjacent edges in 24 exact Godot sprint poses. They remain normalized, positive, and limited to the same four-joint support per cluster. Only 3,920 original primitive-0 joint/weight storage bytes differ; positions, faces, normals, material/UV textures, skeletal poses and animation resources are unchanged.

Same-pose before / candidate:
- Body coincident pairs spreading over 4 mm: 186 → 78 (−58%).
- Body coincident pairs spreading over 8 mm: 129 → 46.
- Largest opening: 36.3 → 28.1 mm.
- Original body edges stretching beyond 2×: 186 → 161; open/multiple-layer pairs lacking an identifiable shared manifold edge were not merged.
- Acute peak faceplant p99 stretch ratio: 1.968 → 1.890. No Android/Windows export or device benchmarking performed.

The next ROI remains the old withers' overlapping/branched surface corners. Do not indiscriminately weld them into the nearby mane.
