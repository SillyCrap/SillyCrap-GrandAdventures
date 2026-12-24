# Cloud Dock and its floating harbour

The harbour that trades with the sky: up the cliff path from the [farm terraces](farm-terraces.md), and the first dolphin stop on [the way up](WORLD_ROUTE.md). It belongs to
the penguins' flying club and to the rats who do the freight. The picture it comes from: `assets/concept_atlas/cloud_dock.jpg`.

It's being rebuilt in three stages (the checklist's overhaul table says how far it is):

1. **The floating harbour**: done. Two mountains that lost their footing, a rope bridge from the shore, one between them. This page is about that.
2. The dock itself: its ground, wharves, hall and freight side. Still the old one (`scripts/cloud_dock.gd` and the `cloud_*` files beside it).
3. The cliffs round it: the blank walls of the trench and either side of the rope bridge.

## The floating harbour

| What | Where |
|---|---|
| The island that rises and falls, the rope bridges, the freight dolphins, everything other scripts ask about | [sky_harbour.gd](../scripts/world/sky_harbour.gd); the passenger network builds it (`network.island_harbor`) |
| The rock: two hanging mountains and seven crumbs | sculpted as volumes, so it has overhangs and a real underside: `tools/land/sculpt_sky_harbour.py`, then `sculpt_sky_harbour.gd`, into `assets/models/sky_harbour/`. How to run them is at the top of each |
| Streets, squares, piers, stairs, houses, the flying club's ramp, brook and fall, fences, lanterns, turtle, notices | [harbour_place.gd](../scripts/world/harbour_place.gd): tables at the top (`HOUSES`, `PIERS`, `THINGS`...), `made["Hall"]` and so on |
| Rope bridges with gates | [wind_bridge.gd](../scripts/world/wind_bridge.gd): `put(parent, from, to, {"wide", "sag", "names"})`. Use it anywhere |
| Who's about | [harbour_folk.gd](../scripts/world/harbour_folk.gd) |

**Up and down.** 2.2 m either way in 24 seconds. Everything on the islands hangs on one moving body. Solid things inside it (houses, piers, stairs) are told every physics step
how fast they're going, so whoever stands on them goes along; if you add something solid later than `build()`, add it to `_still`. The shore's bridge hangs on a hinge at `TIE` and
swings with it. The saddle, the landing and the berth haven't moved: `(297, 37.31, -108.4)` and `(297, 37.31, -102.4)`, plus `bob_offset()`.

**The ground is real ground.** It's an ordinary land object with snow, so there are footprints, drifts that give way and trees that swing and drop theirs, and it goes up and down with them.

**The gap for the bridge** in the crest is cut by `tools/land/sculpt_lower.py` (`WINDBRIDGE`, `MOORED`), and the hole in the edge of the world by `scripts/level.gd`. Move the bridge and both have to follow.

What goes on:

- **The Flightless Club.** Four penguins who can fly, any day now. They run up the ramp, jump off the island, flap, drop like a stone, and the wind throws them back up on the
  yard. It does the same for you: jump off the end of the ramp. ("Last orders before take-off.") Old Tailwind sleeps it off beside the tub.
- **The queue.** It's for nothing, and it goes round in a circle. Everybody's waiting for the one in front.
- **Mind my luggage.** One of the bags in front of the left luggage snores. Hit it, or jump on it: it wakes up, complains, and hops off to somewhere quieter.
- **Freight.** Lugsworth carries a crate to the shed. The shed says it isn't theirs. He carries it back.
- **The crate nobody will sign for.** Addressed to Bear's Peak, *do not lick*, and it glows green under the lid. (Jadeite. A hint, never an explanation.)
- **Pebble.** A small floating rock, tied up so it doesn't get away.
- **The old stone turtle** at the edge of the passengers' square, with honey left at its feet. The turtles were here first; nobody's rude about them, and Keeper Lowtide sees to that.
- **When a passenger dolphin comes in**, everybody stops and looks up. Nobody's rude about dolphins either.
- The departures board: Gloom Wharf is late (gloomy), Bear's Peak is late (bear), Alf's Farm, Alf forgot, and yesterday's was on time.

Tests: `tests/sky_harbour_qa.gd` (half a minute, no game needed: every bridge, stair and pier walked both ways while it goes up and down, and somebody standing on each of nineteen
things for a whole rise and fall), `tests/harbour_folk_qa.gd` (in the whole game: the jump, the bag, the queue), `tests/cloud_island_access_qa.gd` (both players over the bridges and back),
`tests/cloud_arrival_ferry_qa.gd`, `tests/dolphin_scene_clearance_qa.gd`.

Side quests for here (Mind My Luggage, A Light Below the Clouds, Last Ferry Home) are still concepts: [town-side-quests.md](town-side-quests.md).
