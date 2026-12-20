# Snowy Ridge Honey Patrol post

First walk-in stop off the long Lantern Pass → Spires climb. The earlier switchback apex was steep or part of the through trail. The current shelter occupies the small inside bench at world X/Z `(-147,-535)`, reached by turning off near `(-140,-529)`. It is intentionally a separate ridge patrol shelter, not a duplicate of the Bog-side 2 Spoons.

The timber-and-tile shelter is physically open to its fitted porch, with a single supported passage, stone pier feet seated in the hillside, and an unbuilt snow-yard staging spot. The side deck and ramp share one continuous floor collider. The grade of the existing climb was not changed. No new character, arrest gag, trade UI, snowman, or postgame progression was added.

Native Godot regression: `tests/snowy_ridge_outpost_qa.gd` checks live foot support, Stiffles and Larry each entering and returning without jumping, and both directions along the original stretch of climb. Next compare the footprint to the full valley-town concept and fit the interactive snowman yard while keeping the patrol loop separate from pedestrians.
