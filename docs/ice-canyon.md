# The Ice Canyon and the Chasm Settlements

Stop 5 of the [world route](WORLD_ROUTE.md): up out of Lantern Town, through a slot in the ice, and over the chasm by way of the rock needle people live on.
Concept: `assets/concept_atlas/chasm_settlements.jpg` (a guide, not a plan).

## The way through

| | Where (x, z), height |
|---|---|
| The steps out of Lantern Town, the terrace | (0, -28), 2.4 |
| The way up, in stone stairs with a rope to hold and lamps to follow, and off it to the left the lookout over the town | (14, -39) to (-12, -46), 2.4 to 8.4; lookout (-17.6, -30.4), 11.6 |
| The hollow, with a cave in either wall: a boulder shuts the east one; the west one's mouth is half filled by a rockfall, with a log lying across what's left | (0, -58), 8.4 |
| The slot in the ice, along a frozen stream; the ice block across it | (4, -78); block (0.6, -87.6) |
| South bank: tea fire, lodge, rope stall, and up to the bell foundry | (-1, -104), 8.4; foundry (23.6, -101.2), 10.0 |
| The wide bridge to **the needle**, its square and tea fire, and the second wide bridge off it | (-4.6, -110 to -121); (-1.2, -127) to (-0.2, -137) |
| Round the needle on boards to the landing and the lookout at the top | landing (-6, -121.5), 15.45; top (-10.1, -125.1), 22.1 |
| Two narrow bridges higher up: from the foundry's roof to the landing, and from the yurts to a deck halfway | |
| North bank: tea fire, stage, tea stall, two yurts under a patchwork roof | (0, -140), 8.4; yurts (-20.9, -145.6), 10.2 and (-33.6, -146.2), 12.6 |
| Up to Two Falls Camp | (1, -147) to (-0.6, -168), 13 |

Nobody has to solve anything alone: shoves break the ice for anybody (a goat's head does it in one), and the bridges are for everybody. The caves and the pillar are extras:
a goat's charge for the boulder, a llama's scoot under the log, his glide to the pillar with the gold on it (8.8, -118.4).

## Its files

- `scripts/world/canyon_land.gd`: the ground (set into the world like the towns: terrain.gd, SET_IN). `SITES` keeps the ground level under what's built, `WALK` keeps plants off the ways. `lost()` and `fall_limit()`: from where on somebody's falling into the chasm (valley.gd asks).
- `tools/land/sculpt_canyon.py` and `.gd`: the ice walls, the frozen falls, the arch, both caves, the needle and the pillar (`assets/models/ice_canyon/`); `shaders/glacier.gdshader` is the ice.
- `scripts/world/canyon_place.gd`: puts it together: bridges, pots (with their old save names), the ice, the boulder, the log, the map pieces' places.
- `canyon_needle.gd`: square, boards round the rock, the chicks' houses, the top. `canyon_banks.gd`: foundry, bell, lift, crane, yurts, lodge, stalls, stage, garden. `canyon_folk.gd`: who's about.
- New in the kit: `buildings/ledge.gd` (a railed deck of any shape, held up by struts), and for bridges and boardwalks `"low"`, `"back"`, `"heart"` ([buildings/README.md](../scripts/buildings/README.md)).
- **Where the water goes** (`scripts/world/chasm_river.gd`): the stream and its falls are frozen, but the bottom of the chasm is 40 m further down, below the snow line, like the valleys. There the ice drips off into a tarn beside the needle, and a river runs from there past the pillar and out east under Cloud Dock to the clouds, from pool to pool. Cloud Dock's stream joins it on the way (`SIDE`). Its bed is cut by `RUN` in canyon_land.gd and `GORGE` in `tools/land/sculpt_lower.py`: keep it falling all the way. Before Dec 29 the chasm and the valley were closed pits, 21 m deep.
- The chasm goes on east into Cloud Dock's gorge and closes in the west (`tools/land/sculpt_lower.py`, `GORGE` and `slot`).

## Who's about

None of them has a name of their own yet, so they go by what they do ([NAMES.md](NAMES.md)).

- **Three judges**, chicks who left Cheeks's camp, on the needle's square. Whoever falls into the chasm gets marks on cards for it, for the time in the air. From the very top that's a nine, and gold, once a day for each player. Tens for landing on the pillar. **Lookout Chick** keeps "gravity watch" at the top.
- **The Stuck Rat** has his tongue on the ice, because somebody told him it tastes of honey. A shove frees him. He goes back.
- **The Frozen Thief** is in the ice block, in mid-stride. Break it and he finishes the job.
- **The Bell Founder** is as deaf as his bells. Ring the big one and the snow comes off the trees round it. His failures lie in front of the door, sorted: one TOO FLAT, one TOO SHARP, one cracked.
- **The Rope Seller**, **the Tea Goat**, and **two yaks** who've been about to get up since Tuesday.

Tests: `tests/canyon_qa.gd` (`-- part=ways|more|caves|ice|chasm|gags|edge|rest`), and `tests/land_joins_qa.gd` for its borders.

Phone cost (light version, shadows on, terrain and Cloud Dock with it): 456,000 to 650,000 triangles from the five heaviest spots; the aim is 600,000.
