# Glacier Overlook waterline and woodwork

> **History.** The place this describes was rebuilt on Dec 24: see [the farm terraces](farm-terraces.md). The files and tests named below are in git history (before `419e04a6`).

- Weathered grain follows the individual existing rails, posts, waypost,
  sluice gate and float boards. The shared wood shader keeps unit-cube
  defaults for freight docks; the Glacier boxes supply their own dimensions.
- Existing shore rock instances and rail footings use the asset-bank
  stone scan and normal map. Near the tarn and catchpool, the existing
  terrain shader places washed grit on shelves and darker, smoother
  slate nearest the water. Height and an irregular shore mask fade this
  into the original snow and slope. The higher spillway bank is unchanged.
- No new geometry, collisions, routes or water settings. No new texture
  imports; this reuses the scans already in the project.

## Checks

- `tests/glacier_live_sluice_qa.gd`: live entry, timber and stone materials,
  two separate local seats walking to and from the controls, water edges,
  splash/displacement, float and ice drift.
- `tests/glacier_finish_views.gd`: actual authored Glacier objects and a
  cropped sample of the shaped terrain in Godot Compatibility. It isolates
  the materials from the level's distant scenery. Hardware timing remains open.
