# Snowy Ridge Honey Patrol post

First walk-in stop off the long Lantern Pass → Spires climb. The earlier switchback apex was steep or part of the through trail. The current shelter occupies the small inside bench at world X/Z `(-147,-535)`, reached by turning off near `(-140,-529)`. It is intentionally a separate ridge patrol shelter, not a duplicate of the Bog-side 2 Spoons.

The timber-and-tile shelter is physically open to its fitted porch, with a single supported passage, stone pier feet seated in the hillside, and a separate snow yard. The side deck and ramp share one continuous floor collider. The grade of the existing climb was not changed. Two unnamed kids build and rebuild a knockable snowman off the route, with one shared scene for local players and no actor collision. The new patrol court is a separate circuit inside the two existing street arms, not in the through climb. The unnamed local constable and draft animal circle a fitted compact snow-packed court on stone piers, with milk refills and a repeating cart/snowman gag. The named hub patrol and the separate Bog arrest remain unchanged. A visible roadside sign directs hikers to the post, crooked street and snow yard. The new fitted spur joins the street's previously unguarded edge.

Native Godot regression: `tests/snowy_ridge_outpost_qa.gd` checks live foot support, Stiffles and Larry each entering and returning without jumping, and both directions along the original stretch of climb. The fitted patrol court is a local activity for a different unnamed crew, off the original climbing path. `tests/ridge_snow_yard_qa.gd` tested two knocks and rebuilds using Player 2, distance unloading, and the unchanged through trail with each hero.

The snow yard now blends fresh, packed and lightly dirty photo-derived snow at the kids’ clearing using the [shared kit](world-asset-shortlist.md). One local floor-hugging render surface, no collision, no shared terrain edit, no change to normal hoofprints. Compatibility scoped cameras rendered the yard with its two kids; both actual local characters passed the original climb and walk-in post regression. No Windows/Android export or hardware memory benchmark.

## Crooked Main Street

The street now loops back to the climb at (-145.84, -522.08). Four workshops open onto the upper walk. Step inside the milk house, dumpling kitchen, bell maker’s shop and tea house to light the entrance lanterns and hear the chimes. Two intruding pines are excluded locally. The original shelter and snow yard have their own entrances. Run `tests/ridge_street_qa.gd` for the full loop and all four thresholds with both heroes. The ridge court is distinct from the lowland ice-cream store and does not duplicate the payment gag.

## Patrol court verification

The commissioned compact racetrack follows an exact 32% deck plane seated in
the original local heightfield and has a tapered tongue overlapping the
existing unguarded street segment. Real collision keeps the exposed outside
edge guarded, except the wide access opening. This is not another world
location or a duplicate shop. The patrol has one local unnamed constable,
one draft animal and one compact wagon. At the snowman crossing, the kids
remain in the inner court refuge, then rebuild a single shared snowman;
the wagon parks for milk and repeats. It is nonblocking scenic vehicle
activity, not a new passenger ride.

`tests/ridge_patrol_court_fixture_qa.gd` uses the production height sampler
and native heightmap collision in this local area, the actual shelter/street
builders and real imported Stiffles and Larry. Passed 180 full-body cart
support and clearance poses, no-jump both-way walks from the assembled
street into the court and back with both heroes, two full laps, two snowman crushes, three refills and three snowman rebuilds,
and unloading the activity. The complete original street, all four doors
and the return arm also passed with each hero. During two cycles children
remained at least 1.80m from the cart center and 1.76m from the draft
animal center; they wait until both clear before rebuilding. Full Main:
both actual local heroes walked from the original climb to the shelter and
new court and returned without jumps. The preceding assembled Main patrol run also completed three laps,
four crushes and four milk stops; final park/refuge and rim refinement
was then rechecked on the same native local heightmap in the focused
fixture. Physical hardware and LAN are separate checks.
