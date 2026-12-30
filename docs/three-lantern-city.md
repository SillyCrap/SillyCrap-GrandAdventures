# Three Lantern City

Stop 7 of the [world route](WORLD_ROUTE.md): the big one, up the mountain in terraces. Not Lantern Town ([NAMES.md](NAMES.md)).

> "Three Lantern City. It has, at last count, four thousand lanterns. The name was chosen early, and nobody likes to make a fuss."

## Why it's there

The river goes into the rock up in the Spires, and this is where it comes out again: a spring as cold in summer as in winter, which is to say it never freezes. It steams.
Whoever found it first had honey with them. They're still brewing.

From the pool in the park it goes over the lip, twelve metres down into a basin, through the town between a quay and a rock face, under the stone bridge, under the town wall, and on down to
[Two Falls Camp](two-falls-camp.md), where it's the running fall.

The town took the ground it could get: the market on the flat by the river, Paper Street on a shelf over it with a wall of its own, the park and the north ward round the spring,
the brewers on the other bank, a row of houses hung on the cliff over them, the upper town, and the temple on the one piece of rock nobody could build on properly.

## The way through

| | Where (x, z), height |
|---|---|
| The road up from Two Falls Camp, round the corner tower | (109, -280), 32 to (134, -336), 46 |
| **The East Gate** | (122, -337.5), 47.3 |
| Main Street, sidewalks on both sides; the market square, the tea fire | (120 to 62, -340), 48 to 50; fire (87.4, -346.9) |
| **The stone bridge** | (59, -346) to (41, -345), 50.4 to 53 |
| The brewers' yard; up the hill | (30, -345), 54 to (0, -384), 62.5 |
| The upper town, and out by the west to Lantern Pass and the monks' forest | (-40, -404), 67 |

Off it:

- **Paper Street** (53.5), from the square up behind it, with the club that isn't there; a second tea fire in the yard beside it. Stairs go up from the end of it to the park.
- **The spring park** (61.5): the pool, the lip, four of the brothers and sisters from the forest sitting by it, saying nothing.
- **The cliff lane** and the lane to **the lookout** (0, -326), over the wall and the gorge.
- **The temple** (67), up its own stairs, with a pagoda. The back stairs go down from there into the brewers' yard.
- To **Cheeks's camp** from the top of the lane, to **the cat docks** from the road outside the gate.

Everybody can walk all of it, and into nearly every house.

## Its files

- `scripts/world/city_land.gd`: the ground and the river. Baked: `tools/land/bake_big_city.gd` makes `assets/land/three_lantern_city.res`, `tools/land/open_mountain.gd` makes the room for it.
- `scripts/world/city_town.gd`: the houses, streets, walls and bridges. `HOUSES`, `BIG`, `HUNG`: name, where, which way, and an order for the building maker.
- `scripts/world/city_place.gd`: puts it into the game. The ground's always there. The houses go up one a frame when somebody comes within 95 metres; until then the whole town is one light thing,
  `assets/land/three_lantern_city_far.res` (`tools/land/bake_city_far.gd`, drawn by `scripts/buildings/far_town.gd`).
- `scripts/world/city_folk.gd`: who lives there.
- New in the kit ([README](../scripts/buildings/README.md)): `PAVING.walk` (sidewalks), `terrace_wall.gd` (walls that hold a terrace up), `far_town.gd`.

Changed the ground or the houses? In this order, a minute all told:

```
godot --headless --path . --script res://tools/land/bake_big_city.gd
godot --headless --path . --script res://tools/land/open_mountain.gd      # only if the ground, or its border, changed
godot --headless --path . --script res://tools/land/bake_city_far.gd
```

The test says so if you forgot.

## Who's about

None of them has a name of their own yet, so they go by what they do. (The five monks and four sitters come from the forest, with the names they had there.)

- **Twelve keepers**, one to a shop. There's one shop per place ([GLOBAL_ONE_SHOP.md](GLOBAL_ONE_SHOP.md)), and here it's Mountain Paper & Ink, on Paper Street: it sells everybody else's things too, and the map. The others just talk.
- **The doorman** of BOOTS & PANTS. The club moved up to the Spires. Nobody told him to stop, so he hasn't. You're not on the list.
- **The lantern counter**, up by the guild. He's at 3,987. Come near and he's lost count.
- **Twenty-five others**, with somewhere to be.

They sleep when there's nobody within 150 metres.

## What it took the place of

The first Three Lantern City (`scripts/snow_city*.gd`). Its scripts are still there, and still needed: `snow_city.gd` plants the monks' forest until stop 8 is rebuilt (Huli Jing's quest counts the trees),
`snow_city_locals.gd` has the stock of the shops, and Fengxi's board game still has the old town on it (`story/fengxi_tabletop_mirror_review.gd`, on the ground as it was: `high_mountain.gd`, `former_y`).
The old club's empty lookout deck on Paper Street went (`boots_pants_old_turnout.gd`); its tea fire stands in the yard next door. Whoever saved at either of the old fires comes back at the new one.

## Not built yet

Written and looked at on their own, going in next: the honey flume from the brewery to the fountain in the square, that you can slide down, and the fountain (`scripts/world/city_brewery.gd`); the stalls in
Barrel Alley and the strings of lanterns over the streets (`scripts/world/city_yard.gd`). `part=fun` of the test is theirs. After that: the two lifts, the rope bridge over the basin, musicians on balconies,
cats on the roofs. See [the checklist](WORK_CHECKLIST.md).

Tests: `tests/three_lantern_city_qa.gd` (`-- part=ways|more|doors|edge|rest`).
