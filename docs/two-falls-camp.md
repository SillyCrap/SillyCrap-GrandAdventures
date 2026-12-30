# Two Falls Camp

Stop 6 of the [world route](WORLD_ROUTE.md): out of the Ice Canyon's back door, up a meadow under the high rock, and over the gorge on the way to the city.
It used to be called Summit Camp (it never was the summit); files, saves and the map still say `summit_camp`.

## Why it lies like that

The river from High Lake goes into the rock in the Spires, comes out again as the spring in [Three Lantern City](three-lantern-city.md), and leaves the town under its wall. It falls 42 metres into the gorge, runs through it and on down into the chasm by the bell foundry.
That's **the running fall**. **The still one** comes off the block across the gorge from the camp, out of a side valley that only thaws in a good year: it froze, and it hasn't moved since.
The gorge is the river's own work, and so is the rock in the middle of it: that's what it couldn't shift.

## The way through

| | Where (x, z), height |
|---|---|
| Up out of the canyon | (-0.6, -168), 13 |
| The meadow: tea fire, shelter, cocoa stall, the expedition's tents, two snow forts | fire (2.3, -181.5), 13 |
| Off it to the right: the lookout over the gorge, with the scoreboard | (37.6, -207), 15.7 |
| Up along the rim to the brink | (37, -245), 22 |
| **The trestle**, on legs, to the rock | (37.8, -245.6) to (50.3, -249.5) |
| Round the rock on its ledge, by the south, past the icicles | 21.6 to 27 |
| Round the back of it, on boards, to the belvedere on top (an extra) | (60, -250), 33.6 |
| **The covered bridge**, roofed because of the spray, to the far bank | (70.8, -250.1) to (82.3, -256.4), 27 |
| On up to the city | (109, -280), 32.4 |

Something else goes off that road, and nobody's put up a sign: [Medusa's Hollow](medusa-hollow-art.md), behind the running fall.

Everybody can walk all of it. Fall in and you're back at your last fire, and on the scoreboard.
The three-arch market bridge is at High Lake and stays there ([review](XIANHE_BRIDGE_LOCATION_REVIEW.md)): this crossing's a small one, in three goes, each different.
Behind the meadow, by the brink, the ground's exactly as it was: the weaver's door stands on it (`NOOK`, `DOOR`). It belongs to this piece now, not to the mountain: `dungeon_surface_owner.gd` looks for the floor here, and `doc_weaver_summit_campaign_main_qa` walks both heroes to the door and back. The three re-made snowdrifts on the way (`weaver_summit_tread_source.gd`) went with the mountain's own snow; the way's bare, so nothing needs stepping over. The studies that were fitted to the mountain's skin there (`weaver_summit_recess_native_scope`, `_plain_scope`, `weaver_summit_tread_publication_qa`) are retired.

## Its files

- `scripts/world/falls_land.gd`: the ground, half on the lower slopes, half cut out of the high mountain. `SITES` keeps the ground level under what's built. `lost()` and `fall_limit()`: from where on somebody's falling (valley.gd asks).
- `tools/land/open_mountain.gd`: makes room for it in the baked high mountain (`tools/land/mountain.sh` runs it at the end).
- `tools/land/sculpt_two_falls.py` and `.gd`: the still fall, the ice on either side of the running one, the rock in the middle, and the cave behind the water with its ledge (`assets/models/two_falls/`). The rock's tops are the land's own, with the snow, the prints and the path; its sides are sculpted and stand a hand out past them. Moved the ground round there? Do them again (first with `ground`).
- `scripts/world/falls_place.gd`: puts it together. `falls_camp.gd`: shelter, tents, forts, lookout, belvedere. `falls_folk.gd`: who's about. `scripts/props/icicle_chimes.gd`: the icicles.
- New in the kit: `buildings/trestle.gd` (a bridge on legs that find their own ground) and `buildings/covered_bridge.gd` ([buildings/README.md](../scripts/buildings/README.md)).
- `scripts/world/chasm_river.gd`, `DOWN`: the river on from here into the chasm.

## Who's about

None of them has a name of their own yet, so they go by what they do ([NAMES.md](NAMES.md)).

- **The fall watchers**, two of them, on the bench at the lookout. They've been waiting eleven years for the still fall to do something. You can't shift them, only annoy them. The running fall bores them. Whatever else goes over the edge gets cheered and counted on the board: RUNNING FALL 4,015,221, FROZEN FALL 0, EVERYBODY ELSE you.
- **The expedition**, a leader, a porter and a cook, day 214 at the foot of the summit, morale excellent. Now and then they do set off. They get about seven metres, and it's lunch.
- **Two forts**, chicks from Cheeks's camp, at war. Whoever walks in between gets it from both sides.
- **The cocoa goat**, whose sign says WARM.
- **The icicles** on the ledge: shoves and butts ring them, from the longest (low) to the shortest (high). PLEASE DO NOT PLAY THE ICICLES. Play all seven downwards in size and there's gold in it, once a day for each player. Hit one too hard and it's gone until it has grown again.

## What it took the place of

The penguins' old waiting shed at the ferry stop that closed (its sign and its lost property moved into the new shelter), the flags over it, and the strip of powder along the old way up: the whole meadow takes prints now.
The jui jui bushes and Ja-Wu moved to a level clearing on the east side of the meadow. All three of the snow creatures' stretches moved with the new road, and the creatures' floor check knows the camp's own ground (`_falls_floor()` in scripts/snow_enemy_encounters.gd). The jadeite mine's first signpost moved from in front of the covered bridge to the bend after it.

The Dragon's entrance at High Lake checks the shape of four snow banks before it takes them over. It no longer compares their UV, which only says how the snow is drawn.

Tests: `tests/two_falls_qa.gd` (`-- part=ways|more|gags|medusa|edge|rest`), and `tests/land_joins_qa.gd` for its borders.
