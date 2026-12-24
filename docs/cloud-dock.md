# Cloud Dock and its floating harbour

The harbour that trades with the sky: up the cliff path from the [farm terraces](farm-terraces.md), and the first dolphin stop on [the way up](WORLD_ROUTE.md). It belongs to
the penguins' flying club and to the rats who do the freight. The picture it comes from: `assets/concept_atlas/cloud_dock.jpg`.

Rebuilt from the ground up on Dec 24, in three stages: the floating harbour, the dock itself, and the cliffs round both.

## The dock

| What | Where |
|---|---|
| The ground: shelf, hall terrace, lookout, spring, pool and stream, the ledge under the boardwalk, how it drops into the gorge | [dock_land.gd](../scripts/world/dock_land.gd), set into the terrain like every other piece (`Terrain.SET_IN`) |
| Wharves, stairs, boardwalk, houses, stalls, lanterns, fences, the old gate, the turtle, the freight dolphin, the burrow | [dock_place.gd](../scripts/world/dock_place.gd): tables at the top; `made["Hall"]`, `made["Crane"]` and so on |
| The treadwheel crane, and Ballast | [tread_crane.gd](../scripts/world/tread_crane.gd), `tread_crane_rat.gd` |
| Who's about, where they go, what they shout | [dock_folk.gd](../scripts/world/dock_folk.gd) |
| The gorge, the rock pillars, the walls either side | `tools/land/sculpt_lower.py` (`GORGE`, `STACKS`, `gorge()`), baked into `lower_slopes.res` |

| Level | Height |
|---|---|
| The harbour master's hall | 37.0 |
| The lookout (up its own stairs, or over the stone bridge from the hall) | 35.6 |
| Yard, main wharf (26 m wide) and its gangway to the berth | 32.0 |
| The boardwalk along the cliff, past the Hanging Teapot, to the rope bridge | 32.0 to 33.3 |
| The rats' wharf, under the boardwalk (stairs behind the crane, or the crane) | 28.4 |

**After changing its ground**, the slopes round it have to be baked again (`tools/land/lower.sh`), because they come to meet it. The farm and the dock are neighbours: the dock's ground comes to meet
the farm's, never the other way round, and `land_joins_qa` says if they don't.

What goes on:

- **Now hiring.** The crane's a wheel, and somebody has to run in it. Get in and run, either way: the platform comes up from the rats' wharf with Ballast sitting on it, who is the counterweight and has been
  since he was a boy. He has remarks. Get it all the way up and there's a bell and three gold for whoever ran, into their own purse (once in a minute and a half). Stop running with the load up and the wheel
  turns the other way with you in it, faster and faster, until it throws you out. A friend can ride the platform. A friend standing under it gets flattened.
- **Dockmaster Wu is at lunch.** So says the sign on the hall, and so does she, at the noodle stall, from nine till closing.
- **Porters** Pak, Tam and Min each have one box, and carry it there, and tomorrow it comes back.
- **The burrow**: the rats live in the rock under the boardwalk, with a round door and a stove. That's their roof you're walking on.
- **Lookout Lu** reports every dolphin. Some of them are clouds.
- **The old stone turtle** carries a tablet beside the spring. Nobody can read it any more, and nobody's asked it to move.
- The freight dolphin at the main wharf is half asleep with a morning's boxes on. You can get on. She isn't going anywhere.

Its checkpoint is in the yard, `CloudDockApproachFire`. The way to Medusa's shrine is where it always was, and a crest of rock hides it from the farm and from the boardwalk.

Tests: `tests/dock_qa.gd` (`part=ways|walk|edge|rest`: the whole game, a few minutes each), `tests/tread_crane_qa.gd` (the crane alone with real pets, half a minute), `tests/land_joins_qa.gd` (17 seconds).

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
