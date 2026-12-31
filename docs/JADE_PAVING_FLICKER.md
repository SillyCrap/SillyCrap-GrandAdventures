# Jade Town paving overlap and shimmer

The official 0.5.7 source has independent near-coplanar slabs on Gate Street/Market Street, Gate Street/Water Lane, Market Street/Honeycomb Square, Garden Path/Garden Path 2, and Garden Path 2/Honeycomb Square. Native original geometry sampled on a 4 cm grid measured 0.702, 0.032, 0.926, 0.842 and 0.264 square metres of overlapping projected stone area, respectively, including samples with depth separation under 5 mm. The plaza's original rectangular kerb corner strips also overlapped. Some low Gate Street/Garden Path stones intersected the actual terrain surface. This is a verifiable source of depth competition, not a claim that every possible Android flicker is fixed.

Jade-only paving options give each junction one owner, clip only partially covered slabs, and mitre the square's kerb corners. The original square seed and unchanged stones' shapes/materials are preserved. Stone tops have a minimum visual clearance of 65 mm on flat streets and 85 mm on the steeper Garden Path; only the simplified, distant Gate Street requires 95 mm to clear the coarser far terrain. The original ground, foot of each slab, physical collision, terrain, route, authored buildings, materials and other regions' default settings are unchanged. No extra runtime geometry or processing.

Run the native geometry survey with a mobile-style profile:

    LIGHT_WORLD=1 godot --headless --path . --script res://tests/jade_paving_survey.gd
    LIGHT_WORLD=1 godot --headless --path . --script res://tests/jade_paving_survey.gd -- --far-pavers
    LIGHT_WORLD=1 godot --headless --path . --script res://tests/jade_paving_survey.gd -- --far-pavers --far-ground

After each invocation, run `python tools/land/jade_paving_clearance_qa.py PATH_TO_USER_DATA/jade-survey.jsonl` (requires numpy). The script verifies no distinct paving polygons compete at sampled points, zero plaza overlapping surfaces and clearance >5 mm from actual drawn ground. Near survey verifies 494,001 covered paving sample locations. All six existing routes keep no collision bodies. Optional `--preview` renders actual Jade terrain/street/shops and records raycast footing at four junctions; physical ground remains the only walking collider, with max difference from actual ground_y of ~0.032 mm. Native scope is not the full city, actual OnePlus hardware or exact reported camera path.
