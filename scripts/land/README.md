# The land maker

Makes land while the game runs: mountains worn by rain, with rivers, roads, bridges, caves and yards that reshape the ground they are in,
and real rocks, trees, snow and grass on it that react to whoever is there. You write down what you want (an *order*); it does the sums.
The look to aim for is **China's snow mountains**: tall split granite, snow on the ledges, pines hanging off the cliffs. See the concept art.

```gdscript
add_child(LandMaker.make({"form": "pillars", "seed": 3, "size": Vector2(240, 240), "high": 95.0, "place": "snowfield", "with": [
    {"add": "river", "from": Vector2(10, -100)},
    {"add": "flat", "at": Vector2(-30, 20), "building": {"style": "teahouse"}},
    {"add": "road", "through": [Vector2(-110, 90), Vector2(-30, 28), Vector2(90, -80)]},
    {"add": "cave", "at": Vector2(60, 10), "kind": "jade"}]}))
```

The same order always makes the same land. Another `seed`, another mountain.

## The order

| | |
|---|---|
| `form` | (`pillars`) `peaks range hills valley plateau cliff volcano flat`, or a function of your own (`forms.gd`) |
| `size` `high` `step` | metres each way, metres up, metres between points (2) |
| `wear` `blocky` | how much rain it has had, how much the rock breaks in ledges |
| `place` | (`snowfield`) what it is like there, as for buildings: `"valley"`, `"snowfield"`, or `["valley", {"snow": 0.4, "mud": 0.7}]` (`scripts/buildings/places.gd`) |
| `with` | what is done to the ground, in any order (below) |
| `climate` | true: how much snow, green and mud there is comes from where it is in the world (`climate.gd`, [the weather of the lower world](../../docs/west-pass.md)), not from `place`. For every place south of z -240. It brings a layer of its own, `thaw`: strongest halfway between white and green, nothing at either end. The kinds that like it are `thaw pine`, `late leaf`, `thaw bush`, `last snow` and `old grass` |
| `floors` | `[[Vector2(x, z), radius], ...]`: where houses stand with their floor on the ground. Nothing grows or lies there |
| `roof` | `func(p) -> 0..1`: how far in under the rock it is (0 open sky, 1 inside). No snow or frost there, less light, and the weather stays out. The rock over it is yours to put up (`falls_land.gd`, `roofed`). For a cave you can go into, `scripts/world/behind_rock.gd` stops the mountain over it being drawn while everybody's inside (`medusa_hollow.gd` has it) |
| `clear` | the same list, for what stands along the roads: no lamp, cairn or shrine there (where you turn off, or have to see past) |
| `at` | the middle of it, in the world. Everything else in the order is then in the world's own metres |
| `mend` | `func(p, h) -> h`: a last word on the bare ground, after the rain and before anything's built |
| `meets` | `func(p) -> Vector2(how high next door's land is there, how much of that to use)`: joins two pieces of land. See `scripts/world/stump_wood.gd`. `Vector2(INF, m)` leaves the ground as it is, only `m` metres lower: for the side that doesn't give way, so its edge goes in under the other's. **Only one of two neighbours may come to meet the other** (Cloud Dock comes to meet the farm: `dock_land.gd`, `_edge`), and their edges have to overlap by about 3.5 m. `tests/land_joins_qa.gd` says if it worked |
| `scatter` | changes to what lies about: `{"pine": {"share": 0.3}, "boulder": false, "fern": {"per": 0.4}}` |
| `put` | the ones you want in one particular spot: `{"boulder": [{"at": Vector2(3, 8), "size": 1.4, "turn": 0.5, "up": 2.0}]}` (`up`: off the ground; `lean`, `snow`, `moss` if you like) |
| `mist` `frozen` | how far up the sea of cloud comes (a share of the height; 0 for none), how frozen the water is; it works both out for itself |
| `dress` | `false` for bare ground |

A cliff people walk right up to is better sculpted than pulled up out of the grid (`tools/land/sculpt_two_falls.py`, `pillar`): leave the land its flat tops, with the snow, the prints and the paths, let it drop off steeply, and put the sculpted rock round it, standing out a hand past the edge.

**What can be done to it** (`features/`, each explained at the top of its file): `river lake road streets gorge flat hill terraces fields cave`.
`streets` is for towns: `{"add": "streets", "ways": [[line, half as wide], ...], "lanes": [...]}` goes exactly where it's told, level across, and where two of them meet they agree on a height (a `road` finds its own way, and has things standing beside it).
`fields` steps a hillside for farming and puts a dry-stone wall along every step: `{"add": "fields", "hill": func(p) -> height, "share": func(p) -> 0..1, "box": Rect2(...), "step": 1.5}` (`field_walls.gd`; see `scripts/world/farm_land.gd`).
A road along the top of a cliff wants `"fills": 3.0`: its bank then goes down steeply and not out over everything below. A river or a pool up there wants `"lip": 4.0` for the same reason (how fast the ground may fall away outside its banks; it's about 0.5 by itself). Between sheer rock walls give a river `"walls": 11.0`: that's how steeply they stand over it (2.6 by itself, which opens a valley).
They know about each other. A river cuts its valley and always runs down. A road finds its own way at a slope you can walk, takes a
bridge over water and drops and a tunnel where the hill is in the way, and has snow banks and ruts. It never crosses itself: a stop it can
only reach by doubling back is left out, and it says so. Beside it (`wayside.gd`) go lantern posts, a chain along the drop with ribbons and
padlocks, prayer flags, a shrine, piled stones, a broken line of kerb stones (`"kerb": 0.5`, 0 for none), and steps where it is steep:
`{"beside": {"lamps": 26.0, "shrines": 1}}`, or `false`. The steps are real blocks, climbed one by one (`step_up.gd`), never over 0.34 m; `"step": 3.2` makes them that wide, whatever the road is under them. `"no_steps": [Rect2(...)]` keeps a stretch of bare ground (the snow creatures can only come up out of that).
**Water has to get out.** Every hollow is either a lake that runs over somewhere, or it has a way down to the next river and in the end to the clouds. Ice above the snow line, running water below it.

**Telling a river how high to be.** Left alone it finds its own way down. `"levels": [[Vector2(45, -6), 18.6], [Vector2(44, -5.7), 2.5], [Vector2(31, 1), -0.5]]`
sets the water's height from each of those points on, until the next: a drop between two of them is a fall, so a pool, a mill race or a canal comes out where
the town needs it.

**Bridges belong to the road.** They are laid with real slabs or boards, a few more of which run on past each end and thin out, and snow blows in over the join:
no straight line where one stops and the other starts. Nothing grows on a deck.

In the cold, rivers carry broken sheets of ice (`ice_sheets.gd`: solid, they tip under whoever's on them, and break; `"sheets": 6` on the order sets how many),
falls freeze from the sides in (one skin of ice over the edge, swelling over ledges, icicles under each), slow water skins over and a lake can be walked on (`ice.gd`). A cave cuts its way in, opens a
mouth and makes sure there is hill on top; the hillside is cut right along the mouth (`Sheet.bore` in `skin.gd`), so rock and hill meet with no gap. A yard can have a building from the building maker put on it.

## Land that is already there

Features are worked in a fixed order: hills, lakes, rivers, yards, roads, caves. A road comes in level to a yard that's already there. `"turn_at": 45` on a yard
turns that round: it's dug in beside the roads and leaves them alone. `"cut"` and `"fill"` say how steep a yard's sides are (4.5 is a terrace wall, for houses one
above the other). `jade_town.gd` `yards()` does both.

`LandMaker.on(ground, [features], order)` does the same to any grid of heights (`ground.gd`), and returns the land; `.build()` gives the node.

**A new piece set into old ground** (the Honey Bog, `scripts/world/bog_land.gd`, is the one to copy): give it a box, an `at`, a `meets` that hands back the old height along the edge, cut the
box out of the old terrain (`Terrain.SET_IN`), and check there's no step or gap along it (`tests/honey_bog_qa.gd -- part=edge`). A lake can have any outline: write its bed into `mend`.

## The high mountain

Everything north of z -240 (Two Falls Camp to Bear's Peak) is sculpted ahead of time and kept in `assets/land/high_mountain.res`. What's *written* in
`scripts/high_mountain.gd` (the trail, yards, lakes, tunnels, `height_at()`) still says where people walk, and the sculpting never moves that ground, nor
anything that stands on it. It shapes all the rock in between: ridges, horns, gullies, ledges with snow on them, and enough mountain over every tunnel.

**After you change the trail, a yard, a tunnel, or put up or move something that stands on the mountain, make it again:**

    tools/land/mountain.sh godot          # about two minutes: surveys the game, sculpts, bakes
    godot --headless --fixed-fps 60 --path . --script res://tests/mountain_rock_qa.gd

The test says when the bake is out of date ("spots differ"). The file's about 24 MB, so collect your changes and bake once, not for every metre.
How the rock looks is decided in `tools/land/sculpt_mountain.py` (`horns()` for the peaks, `lie()` for the flanks, `layers()` for snow, scree and green);
which trees and rocks grow on it in `scripts/world/mountain_rock.gd` (`ORDER`). To look at it without starting the game:
`tools/land/sheet.gd -- baked=res://assets/land/high_mountain.res view=...`. Any other land can be kept the same way (`scripts/land/baked_land.gd`). Whatever a baked land strews over ground that isn't its own any more is left out when it's built (`ours()`), so a new place on top of it doesn't get its old trees.

**A small thing in the way** doesn't need a new bake: `baked.press([[from, to, how far out], ...])` before `build()` cuts the rock back below that line and leaves a cliff round it, in
a few milliseconds. Bee-lantis is kept clear like this (`bee_lantis()` in `mountain_rock.gd`): it's only there after the bear, so the survey never sees it.

## The lower slopes and the skyline

Everything round the lower places (Stump House's crack, the bog, Jade Valley, Lantern Town, the climb up to z -240, the pass, Medusa's hollow) is made the same way:
`assets/land/lower_slopes.res`, put up by `scripts/world/lower_slopes.gd`. What's written in `scripts/terrain.gd` still says where people walk. The towns stand in
their own pieces and lean on it. The ranges beyond are one landscape too: their outline is `assets/land/far_ranges.res`, and every gully, ledge and patch of snow
on them is on a map laid over it, `assets/textures/land/far_ranges.webp` (`shaders/far_range.gdshader`), so they cost next to nothing.

**After you move a trail, a floor or a building down here, or the high mountain's edge has changed:**

    tools/land/lower.sh godot             # about four minutes; needs pyfqmr as well
    godot --headless --fixed-fps 60 --path . --script res://tests/lower_slopes_qa.gd
    godot --headless --path . --script res://tests/land_joins_qa.gd      # every border: ground on both sides, same height (17 s; -- only=jade for one)
    godot --headless --path . --script res://tests/valley_city_qa.gd

How the rock's shaped is decided in `tools/land/sculpt_lower.py` (`shape()`: what's held, how it leans back from the towns; `layers()`: snow and green), the skyline in
`tools/land/sculpt_far.py` (`shape()` for the ranges, `details()` for what's on them).

**The city you see from Lantern Town's lookout** (`scripts/world/valley_city.gd`) stands on a piece of its own south of all that. Nobody gets there, so it's lean: a hill
shaped with the land tool, houses drawn with the building kit at a few hundred triangles each, one mesh to a kind. A new kind of house is a line in `HOMES`; where they
stand is worked out along the terraces (`BANDS`). After changing it: `godot --headless --path . --script res://tools/land/bake_city.gd`, then its test. It's also how to
make the next far-off town.

**A ledge or a block that has to be just so big** (a step of the climb, a gatepost): `Rocks.hewn(size, middle)` in `rocks.gd` is a box of living rock whose cracks and beds
run on into the land round it, `Rocks.one(mesh, place)` puts it up, `Rocks.fringe(size, seed)` hangs icicles off its edges.

## Adding to it

```gdscript
LandMaker.register("crater", func(land, f): ...)     # change land.g.h and land.g.layer("mud"); land.within(line, metres) says which points
LandMaker.scatter("toadstool", {"make": func(seed, land): return my_mesh, "likes": {"green": [0.3, 0.7]}, "per": 0.02, "near": true})
```

`dress.gd` lists everything that is scattered, what sort of ground each likes and what the settings mean. Rocks are made in `rocks.gd`,
plants in `plants.gd`. A mesh of your own (a .glb) will do just as well: return it from `make`.
**Rock that has to overhang, or have an arch through it**, is more than a map of heights can do. `tools/land/sculpt_cave.py` sculpts the cliff over the bee cave as a solid (how far is every
point from the rock?): columns, beds, cracks, a hollow, what's in its way cut out; then turns that into a near mesh, a far one, one to bump into, and spots where something could grow. It takes
ten seconds. Copy it for the next one. `skin.material()` draws it like any other ground (COLOR: road, wet, snow, green; UV2.y below 0: how much of the sky it can't see).
The same way: `sculpt_hive.py` (the Queen's hall), `sculpt_bowl.py` (the ring of peaks round Bee-lantis, and a statue), `sculpt_cloud.py` (clouds).

Textures: `python3 tools/land/paint_ground.py` (rock, earth, grass, mud, snow...), `paint_stone.py` (the same from close by: broken stone, river stone, moss,
lichen) and `paint_plants.py` (leaves, bark). Free to use: it is all painted by the scripts.

## It notices you

`life.gd` looks after anyone in the groups `pet` and `folk`. Nothing needs setting up.

- **Snow** takes footprints and troughs, which fill in again over three minutes. On an edge, by a road and at the foot of a rock it lies loose:
  tread on it, or land hard near it, and it breaks off and falls; now and then a bit goes by itself. It builds up again.
- **Mud** takes deep prints with a rim, squelches and spatters, holds on to your feet (`underfoot`), and closes up again.
- **Grass and plants** lean with the wind, part round you and lie down where you have been, then get up. Bushes and boughs drop their snow.
- **Snow that lies about** (drifts, banks, cornices: anything with `"white"` over 2) is made of `rocks.gd white()`, `shaders/land_snow.gdshader`: the ground's own snow, with a torn rim. On boughs and logs it's `Pen.mound()` in
  `plants.gd`. On steep rock it stays on ledges and in cracks (`land.gdshader`). Look at it close up **and** from 80 m in both renderers: from far off a little white in every needle turns to beige. A kind with `"lies"` is told, when it's put up, how the ground goes under every single heap (`dress.gd settled()`), and its shader bends it to that, so it lies over a hump or down a bank instead of being cut off by it.
- **What gathers at a tree's foot** (`dress.gd _feet()`) measures the ground eight ways round first: on a bank, a hollow's edge or beside a path it's made smaller till it lies flat, and it never lies on the path.
- **Bamboo** is drawn as cane (`plants.gd`, `Pen.cane()`): green to straw, a dark line at every joint and the bloom under it.
- **Trees** swing when they are hit and lose their snow; it comes back. So do bushes, though they aren't solid: whatever swings at something calls
  `Life.swipe(tree, where, which way)` (gloves, head-butts and Casey's bottle do). Over grass or open snow it flattens the one and throws up the other.

### Trees

`plants.gd` draws them: `pine(seed)`, `tall_pine(seed)`, `leaner(seed)` and so on, each with a plainer self for further off and, for the pines, a photograph
for far away. The leaves, needles and photographs are one sheet, five rows of four, painted by `tools/land/paint_plants.py`. Changed a pine? Photograph it
again: `godot --path . --script res://tools/land/bake_trees.gd` (needs a screen), then run `paint_plants.py`, then import.

`plants.gd grove([[seed, foot, height], …], snow, light)` is a few pines on one mesh with its simpler selves as levels of detail, for anything that just wants
a mesh to plant. `shed.gd` is the snow coming down off one, `twig.gd` the twigs; `things.gd` does both for every tree on a land when it's hit.

## Looking at it

    godot --path . --script res://tools/land/sheet.gd -- 'order={"form":"peaks","seed":5,"place":"snowfield"}' eye=0,60,150 look=0,10,0 out=/tmp/a.png
    godot --headless --path . --script res://tests/land_qa.gd        rivers run down, roads can be walked, prints fill in, loose snow falls

`view=x,+3,z,x,+2,z` adds a view from 3 m above the ground; `walk=x,z,x,z` leaves footprints.

## Phones and handhelds

`scripts/visual/how_fine.gd` decides how finely land and buildings are drawn. On a phone the plain shapes take over sooner and cast the shadows,
and the grass is thinner; what's there, what's solid and what happens stay the same. So give anything heavy a `plain` shape. What a place costs:

    godot --rendering-method gl_compatibility --path . --script res://tools/how_heavy.gd -- file=my_order.gd view=x,+1.6,z,x,+1.6,z what=1 lite=1

A view from the ground should stay under about 600,000 triangles with `lite=1`. `LIGHT_WORLD=1` in the environment runs the game or a test that way on a PC.

**Falls under 8 m** come down in front of the rock (it's cut back sheer behind them) and reach the water below; the sheet only runs in under a bank as far as there's ground over it.

**Tall falls.** A river that goes over anything higher than 8 m gets a proper waterfall by itself (`long_fall.gd`): it leaps clear of the rock, comes apart on the way down, and stands in
its own mist, with a pool dug under it (`"pool": 1.6`, how much wider than the river). On its own, anywhere: `LongFall.make(lip, y_foot, way, wide)`.
