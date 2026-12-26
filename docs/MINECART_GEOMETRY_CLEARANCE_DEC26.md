# Mine wagon mesh clearance, Dec. 26
The witnessed minecart clipping was reproduced using actual authored rail, production Mine geometry, and native near mountain meshes (including the mouth apron). A test-only triangle collider per nearby visible mesh is queried with a 1.50x1.60x2.70m passenger volume sampled twice per rail metre. Not a rendered full-world GPU benchmark. High terrain source remains unchanged.

* Honeyvein: moved one HoneyPot away from rail, preserving its asset and pickup; 6 -> 0 overlapping samples.
* Cliffworks: mineral buttress moved 3m out of rail. The 965.7m track includes steep slopes that previously passed through a horizontal wagon cabin. Grade-aware level cabin now rises only enough to clear the real upcoming rail; wheels follow sampled rail and adjustable steel axle struts connect cabin. Raised only the affected existing overhead yokes by .98m, preserving them. 165 -> 0 overlaps. Caldera, both short cliff lines, main JadeIncline descent and hidden East stay 0.
* Still open: Falls Arcade has six overlap samples (d4.5-7, near -181,160,-774) from pedestrian mouth boardwalk, six (d173.5-176, near -60,163,-835) from terrain apron. Secret Survey West has 42 overlapping samples over four terrain windows (near -229,156,-737; -337,32,-513; -304,-31,-384; -262,-67,-314). No changes to these routes or certified terrain in this patch. Do not remove existing walk routes or disable their real collision to conceal clipping.
* JadeBores authors the source cut via tools/land/mountain.sh, documented survey/sculpt/bake sequence, producing assets/land/high_mountain.res. Any fix to these remaining terrain overlaps needs native route retest and new exact high-land baked payload plus regeneration/reseal of physical and streamed terrain packs (see HIGH_PREPARED_GENERATION.md). No change to validity checks.

Native commands:
```
LIGHT_WORLD=1 godot --headless --fixed-fps 60 --path . --script res://tests/minecart_visual_clearance_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 --path . --script res://tests/cliffworks_ride_qa.gd
```
Actual full Cliffworks round-trip, production Stiffles physics Pet in real moving basin (6008 fixed ticks), no teleport or rider loss; actual wheel clearance exact to .0000m, maximum cabin lift .969m, rider drift .507m, floor remains horizontal. Scope: six native checks passed, actual local high-terrain route collision included. Hardware playtest and all-mine art review still warranted.
