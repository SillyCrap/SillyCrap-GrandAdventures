# Glacier Tarn: lower catchpool walk

> **History.** The place this describes was rebuilt on Dec 24: see [the farm terraces](farm-terraces.md). The files and tests named below are in git history (before `419e04a6`).

The upper overlook and its optional meltwater race were already playable, but the lower catchpool was isolated by a steep western shoulder. An actual assembled-Main survey of the original terrain measured floor normals as low as 0.31 on that shoulder; in places the visible relief was more than 2 m above the actual contact surface. The directly attempted descent encountered terrain more than 3 m below the proposed walking grade.

A narrow, winding maintenance boardwalk now connects the existing dry overlook spur to the south bank. It follows a gentle rounded crest and wraps around the water without altering the terrain, feeder, falls, water level, drain or sluice. The treads have individual timber seams and continuous local heightfield contact instead of separate collision steps. Both low rails remain open at the trail connections. The support feet are seated below both real heightfield triangles and visible terrain at their footprint corners, and the timber/stone boxwork uses shared materials and merged meshes. Two smaller shore stones replace the large decorative boulders previously overlapping the walk beside the unchanged drain. Local dressing and foliage clear the deck; the original global random planting stream is retained. The entrance is west of the five original checkpoint seats. The warning sign reads “LOWER POOL / NO LLAMA DIVING.”

## Verification

- tests/glacier_lower_survey.gd captures a real production collision-vs-render grid and the terrain sample for local native previews; tests/glacier_lower_profile.gd audits cross sections against that sample.
- tests/glacier_lower_walk_qa.gd drives the real Stiffles and Larry from the existing upper walking trail to the southern catchpool bank and back, with no teleport, jump or respawn. It checks deck rays, grounded feet, grade, clearance over the pool, five-seat checkpoint and stock water/animal/station nodes.
- tests/tarn_shore_life_qa.gd verifies the existing penguin perch, lookout visibility, swim/wake and remote sleep. tests/glacier_live_sluice_qa.gd verifies both local seats can reach the working gate and rock controls, float and ice still drift, and the stock spillway edge stays in the terrain.
- tests/glacier_lower_views.gd captures local native Compatibility views using the actual sampled terrain and Glacier builder. These are not whole-world gameplay screenshots. Device-specific FPS and broader cliff/water art remain open.

The work is a focused lower-shore connection, not a final area fidelity score.

Measured native result: all 69 deck-center rays hit the new contact surface, all 22 support feet were buried below the actual terrain, minimum deck-underside elevation above the lower water level was 0.640 m, and maximum centerline grade was 0.638 (the short entrance ramp). The recorded route is 48 actual floor samples each way. The first three tread rows feather into the existing snowy approach; subsequent cross sections were audited against the sampled terrain. The public-trail exit retains all five checkpoint seats.
