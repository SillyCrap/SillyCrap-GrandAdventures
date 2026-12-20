# Snowy Ridge Honey Patrol post

First walk-in stop off the long Lantern Pass → Spires climb. The earlier switchback apex was steep or part of the through trail. The current shelter occupies the small inside bench at world X/Z `(-147,-535)`, reached by turning off near `(-140,-529)`. It is intentionally a separate ridge patrol shelter, not a duplicate of the Bog-side 2 Spoons.

The timber-and-tile shelter is physically open to its fitted porch, with a single supported passage, stone pier feet seated in the hillside, and a separate snow yard. The side deck and ramp share one continuous floor collider. The grade of the existing climb was not changed. Two unnamed kids build and rebuild a knockable snowman off the route, with one shared scene for local players and no actor collision. The actual patrol cart loop, fuel stop and lowland arrest gag are not attached here.

Native Godot regression: `tests/snowy_ridge_outpost_qa.gd` checks live foot support, Stiffles and Larry each entering and returning without jumping, and both directions along the original stretch of climb. Next compare the footprint to the full valley-town concept and fit the separate patrol path without crossing the porch or creating a second officer. `tests/ridge_snow_yard_qa.gd` tested two knocks and rebuilds using Player 2, distance unloading, and the unchanged through trail with each hero.

The snow yard now blends fresh, packed and lightly dirty photo-derived snow at the kids’ clearing using the [shared kit](world-asset-shortlist.md). One local floor-hugging render surface, no collision, no shared terrain edit, no change to normal hoofprints. Compatibility scoped cameras rendered the yard with its two kids; both actual local characters passed the original climb and walk-in post regression. No Windows/Android export or hardware memory benchmark.

## Crooked Main Street

The street now loops back to the climb at (-145.84, -522.08). Four workshops open onto the upper walk. Step inside the milk house, dumpling kitchen, bell maker’s shop and tea house to light the entrance lanterns and hear the chimes. Two intruding pines are excluded locally. The original shelter and snow yard have their own entrances. Run `tests/ridge_street_qa.gd` for the full loop and all four thresholds with both heroes. Patrol routing and the lowland store still have separate work outstanding.
