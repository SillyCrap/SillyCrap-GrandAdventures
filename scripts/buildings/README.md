# The building maker

It makes Chinese buildings while the game runs, and the docks, streets, walls and furniture that go with them. You say what
you want in a few words; whatever you leave out, it decides for itself.

**How it works, in short.** Think of a very quick builder with a big box of parts and a pair of dice.

1. You give it an *order*: "a teahouse, number 7".
2. It rolls its dice for everything you didn't say: how many floors, which roof, what's in the windows. Number 7 always rolls
   the same, so the same order always gives the same teahouse. For a different one, change the number (the *seed*).
3. It looks at the *place*, and changes its mind to suit: steep roofs in deep snow, stone in the rocks, legs over water.
4. It takes parts from the box (doors, windows, lanterns, bins, honey pots...) and puts them where there's room.
5. It joins everything up into one model that's quick to draw, with a plainer one for far away, floors and stairs to walk on, and
   a list of what can break, swing, ring or slide off.

There are no saved models of buildings. The code *is* the building.

## Using it

```gdscript
BuildingMaker.put(level, Vector3(12, 0, -40), PI)                          # one that suits that spot in the game's world: it looks round for itself
BuildingMaker.put(level, at, yaw, {"style": "shop", "trade": "honey"})     # the same, but you've decided some of it

add_child(BuildingMaker.make({"style": "teahouse", "seed": 7}))            # just make one; you put it somewhere
add_child(BuildingMaker.make({"style": "house", "seed": 3, "place": "marsh", "storeys": 4}))
add_child(BuildingMaker.make({"style": "teahouse", "seed": 5, "tipsy": 0.8}))   # it's had a few: leans, and the roof sags (0 to 1; "leans": -1 for the other way)

BuildingMaker.street(parent, path, seed)                                   # a row of them along a line of points
BuildingMaker.lane(parent, path, seed)                                     # both sides of a street, with bridges and lanterns across it
BuildingMaker.join(parent, made)                                           # bridges and strings of things between buildings you've already got
BuildingMaker.fence(parent, path, "bamboo", "moon_gate")
BuildingMaker.piece("street", "vending")                                   # one part, on its own
```

Everything an order can say is listed at the top of `building_maker.gd`.

| Ask for | What there is |
|---|---|
| `style` | house, shop, teahouse, temple, pagoda, gatehouse, workshop, dock, stilt, pavilion, roundhouse, stone_hut, cliff |
| `place` | town, snowfield, peak, crag, mire, marsh, river, rainforest, valley, ashland, cave, tunnel, mountainside, jade_mine, or numbers: `{"mud": 0.8, "wind": 0.5}` |
| `trade` | what a shop sells: honey, booze, magazines, tea, noodles, hats, boots, hay, weed, general |

A brewery, or a honey shop that's done well: `"honey_eaves": 0.8` (0 to 1): honey over the edges of its roofs, in strings, with no snow where it comes down. The lowest ones drip on the street.

A balcony somebody should be able to walk on to from outside: `"gaps": {"0:3": [[2, -1.1, 1.1], 1]}`, by part and floor (`"0:3"`: the only part, three floors up). Each is a side of the house (0 front, 1 its +x,
2 back, 3 its -x) for a gap in the middle of the rail, or `[side, from, to]` in metres along it. `"balcony_wide": 1.7` makes room to walk past the posts (Larry's box doesn't turn with him: 1.7 will do for a house that's square to the map, one that stands at 20 degrees or more needs 2.0). Stairs up the back come down on the side `"hand"` says (1 its +x, -1 its -x): on a slope take the higher one, and `"stair_foot": -0.5` lets them go on down to ground that's lower than the house. `"bare_decks": [3]` leaves the little roof under that balcony off, when there's a hillside or another house right behind it
(the houses on the cliff in `scripts/world/city_town.gd`, `HUNG`).

`plot(plan)` says how much ground one needs, and `bore(plan)` what has to be dug out of the hill for a cliff house.

## Docks

For the flying dolphins, so they hang in the air off a cliff. Room for the dolphin comes first: it's 31 m long, 32 m across the
wings and hangs 20 m down, and nothing on a dock is ever in its way.

```gdscript
const DOCKS := preload("res://scripts/buildings/harbour.gd")
var made := DOCKS.harbour(level, at, seed, {"place": "peak"}, ground)      # {"berths": 2} for two dolphins at once
for b in DOCKS.berths(made): ...                                          # {"saddle", "land", "yaw"}: what DolphinFerry.build_circuit wants
```

Every berth gets a signal post (`berth_signal.gd`): red smoke and the upper lantern while there's nothing to get on, green smoke and
the lower one while a dolphin's in and taking passengers, blinking when she's about to go. Nothing to wire up. It asks whatever's in the
group `dolphin` whether it `boards(there)`. For a dock that wasn't made here: `SIGNAL.beside(parent, saddle_transform)`, and it finds its
own spot. Other lamps on docks aren't red, so that red always means wait.

`downdraft.gd` blows the snow off when a dolphin comes in, leaves or goes by. For a deck that wasn't made here:
`DOWNDRAFT.on(parent, at, Vector2(12, 8), 0.8)`. Anything with wings joins in once it's in the group `dolphin`.

## Town walls and paving

```gdscript
const RAMPART := preload("res://scripts/buildings/rampart.gd")             # a wall you can walk along: battlements, corner towers, gates with a hall on top, stairs
RAMPART.put(parent, [Vector3(...), ...], {"high": 5.4, "bed": ground, "gates": [{"at": Vector2(20, 0), "name": "East Gate"}], "stairs": [{"at": Vector2(8, 0), "way": 1}]})
# "openings": [Vector2(4, 0)]   a gap in the low wall inside, for a ramp or a bridge of your own        "landings": [Vector2(12, 0)]   a gap in the battlements, where something comes alongside
# "cliff": true                 it stands on the edge of a rock, so there's wall all the way down        "tops": [{"at": Vector2(20, 0), "turn": 20.0, "over": 0.7, "order": {...}}]   what stands on the tower near there

const PAVING := preload("res://scripts/buildings/paving.gd")               # every slab a stone of its own
PAVING.street(parent, [Vector2(0, 0), Vector2(20, 3)], 6.0, ground)        # along a line, with a kerb
PAVING.walk(parent, [Vector2(0, 0), Vector2(20, 3)], 2.7, 4.3, ground)      # the sidewalk beside it: from 2.7 to 4.3 metres off the middle, with a kerb (`gaps`: where it leaves off)
PAVING.square(parent, PackedVector2Array(corners), ground, {"stones": "comb", "rings": [3.2]})      # a yard, paved like a honeycomb, with a ring of amber ones
```

A terrace on a hillside wants something to hold it up:

```gdscript
const RETAIN := preload("res://scripts/buildings/terrace_wall.gd")         # a stone wall down from a line of points to whatever's below: buttresses, drains with ice under them, a rail on top
RETAIN.put(parent, [Vector3(...), ...], ground, {"rail": "stone", "gaps": [[4.0, 6.5]]})      # (gaps: metres along it, where stairs come up.) The drop's on the right as you go along the line; "rail": "stone", "wood", "wall" or ""
```

And a whole town wants to be cheap from far off: `far_town.gd` takes everything under a node and leaves out what you can't see from there, so it can be kept as one light thing (`tools/land/bake_city_far.gd`).

A wall's `tops` say what stands on its corner towers: `[{"at": corner, "order": {...}, "turn": 225.0, "over": 0.75}]` (`over`: metres towards the outside, so
people can get past it). Its meta `walk` is a line you can walk, all the way round on top.

Two orders that go with walls and hills: `"ways": [0, 2]` says which faces of an open pavilion (a round one too: 0 to its number of sides) have a gap in the rail (0 front, 1 its right as you look
out, 2 back, 3 left), and `"all_round": true` puts windows in the back as well.

## Things to play on

`scripts/props/play/`: `honey_slide.gd`, `seesaw.gd`, `roundabout.gd`, `swings.gd`. Each is `load(...).put(parent, Transform3D(...))`, and works for anybody
`scripts/props/play/flume.gd`: a honey slide as long as you like, through the air on its own legs: `put(parent, [points along the bottom of it, from the top], ground, {keep func(Vector2) -> bool: may a leg stand there, pool: how high what it runs into is})`. A metre down in five is about right.
who gets on, players or townsfolk. `toy.gd` is what they have in common, for the next one. Test: `tests/playground_qa.gd`.

## Adding to it

You never have to change the maker itself.

- **A model of your own.** Drop a `.glb` in `assets/building_parts/<slot>/` (say `door/`). It's in the box. A `.json` beside it with the
  same name can say more: `{"styles": ["shop"], "weight": 2, "fit": "stretch", "turn": 180}`.
- **A part drawn in code.** Origin at its foot, facing +Z, in metres:
  ```gdscript
  const PIECES := preload("res://scripts/buildings/pieces.gd")
  PIECES.register("yard", "milk_churn", func(s, size, r, look):
      s.turned(PackedVector2Array([Vector2(0.2, 0), Vector2(0.22, 0.5), Vector2(0.1, 0.62), Vector2(0.12, 0.7)]), Vector3.ZERO, "bronze"),
      {"weight": 2.0, "styles": ["shop", "workshop"]})
  ```
  `s` is the drawing kit (`shape.gd`): `box`, `beam`, `post`, `turned`, `tube`, `sheet`, `egg` (any squashed ball), and `solid` for what you bump into. Wrap it in
  `s.loosen("clay")` ... `s.fixed()` and it breaks; `s.hang(top)` ... `s.unhang()` and it swings.
- **Snow on things.** `s.cushion(size, mid, deep)` for square tops, `s.cap(radius, mid, deep)` for round ones (barrels, stumps, posts).
- **Struts against rock.** Walks, ledges and balconies take `"rock"`, a `TriangleMesh` of the real rock: each strut then goes to where the rock is, and one that finds none isn't built. A height map won't do, it can't see an overhang.
- **Soft things.** `s.cushion_of(size, mid, deep, "knit")`, `s.blanket(size, mid, down, "quilt")` for a made bed, `s.dropped(size, mid, on, "wool")` for
  one thrown over something ([on] says how high that is), `s.curtain(wide, tall, top, "cloth")`, which stirs in a draught. Between `s.soft(foot, top)` and
  `s.firm()`, whatever you draw sinks under whoever stands on it and wobbles when they land; `s.springy(size, mid, 0.85, "feather")` throws them
  back up (hay is about 0.6, `"hay"`).
- **Finishes for indoors.** `"glass"` (`s.pane(size, mid, "glass")`: see-through, frosty in the corners, lit from inside at night, and it breaks),
  `"hay"`, `"straw"`, `"wool"`, `"quilt"`, `"knit"`, `"fur"`, `"rope"`. `s.shade(size, mid)` puts the soft dark under a thing that stands on a floor;
  `s.shade_along(from, to)` does it along a wall. Real light: `Fire.make(wide, high, reach)` (`scripts/props/fire.gd`).
- **Glassware and kitchen things.** `goods.gd` has jars, bottles, crocks, mugs and shelves to put them on (`Callable(GOODS, "_honey_jar").call(s, at, r)`).
- **A place.** `PLACES.register("orchard", {"green": 1.0, "wet": 0.2})`. `PLACES.regions["my_site"] = "orchard"` ties it to a site on the game's chart.
- **A rule.** What a place does to a building: `PLACES.rule("wind", func(plan, k, r): plan.eaves -= 0.2 * k)`.
- **On a phone** (`LIGHT_WORLD=1`, `FINE.lite`) a house is drawn with about 40% fewer triangles, and it has to come out **exactly the same house**: the same dice, the same things to break, the same
  places for everything, or host and guest don't agree on what's been smashed. So never leave out a `loosen()` or a dice throw there, only corners and sides nobody sees. The kit helps: `box`, `stand` and `beam` take
  `hidden`, the faces that are against something (FRONT 1, BACK 2, RIGHT 4, LEFT 8, TOP 16, BOTTOM 32); `leaf(..., drawn)` with false only takes up room; round things and sheets get plainer by themselves. Whatever
  isn't drawn is still measured (`full`), so everything fits where it fits on a PC.
- **Its shadow on a phone** is thrown by a few plain slabs (`casts`): whatever you say is `solid`, and the slopes of the roof. If something ought to throw a shadow and isn't solid, add it to `s.casts`.
- **What it hides.** The renderer doesn't draw what's behind a house (PC and phone). It goes by `blocks`: walls with their windows shut, floors, roofs, the foundation. A wall of your own can say
  `s.block(size, mid)`, but only if it's solid right to its edges, never a door or anything with a gap in it. It goes when a window's broken. `tests/buildings_qa.gd` looks at every house from all round for holes.
  The ground does the same for a land without caves: `load("res://scripts/land_cover.gd").beneath(land)`.
- **Something else altogether.** `BuildingMaker.own(key, order, func(s, r, look, plan): ...)` gives you the same drawing kit, near and far
  versions, things to bump into and sharing, for anything you like. The docks are made with it.

**Made with it already, to copy or to use again:** a house with a loft, fire and beds (`scripts/world/stump_house.gd`); mud huts shaped like frogs, with a lounge and a tea
stall (`frog_hut.gd`, or just `"style": "frog"`); walks on posts that bend, dip and have rope rails (`Boardwalk.lay(parent, points, {"bed": ground, "wide": 2.3})`, `boardwalk.gd`; along a cliff add `"cliff": true`: struts back into the rock, and a rail only where you could fall; `"open": [[6.4, 8.8]]` leaves a gap in it; round a pillar of rock add `"heart": Vector2(x, z)`, its middle, and all the struts go that way); railed decks of any shape hung on a rock face (`Ledge.put(parent, [corners in turn], height, {"bed": ground, "heart": Vector2(x, z), "open": [0, [2, 1.0, 2.6]]})`, `ledge.gd`: `open` names the edges without a rail, or a piece of one); a bridge on braced timber legs, each as long as it has to be, for roads and railways (`Trestle.put(parent, a, b, {"bed": ground, "wide": 3.4})`, `trestle.gd`), and a roofed one on stacked logs with benches and a little tower (`Covered.put(parent, a, b, {"names": ["TO THE FALLS", "TO THE CITY"]})`, `covered_bridge.gd`);
docks you can swim up onto (`swim_dock.gd`); stone lanterns (`piece("street", "stone_lantern")`, three sorts, by seed), stepping stones, roots and flags (`scripts/world/bog_banks.gd`); a rope bridge between two gates (`scripts/world/wind_bridge.gd`); a crane with a wheel to run in and a lift (`scripts/world/tread_crane.gd`); a rocking chair (`scripts/props/rocking_chair.gd`).

The slots: `base steps post door window wall rail bracket ridge_end finial hanging sign awning chimney yard plant vine charm sill
shingle street guard fence gate crop backyard strung room` and, for some places only, `path spout buttress roof_weight dock`.

## House rules

- **Everybody here is an animal.** Doors, steps and handles are for hooves, paws and horns. Nothing should need fingers.
- **Everyone fits.** Ways through are made for Casey in a hat (2.25 m). The yak stays outside, and Bear's a boss.
- **Rocks belong on the ground**, never on roofs. Stone houses have stone roofs, not tiles.
- **Painted look**, no black outlines. If it repeats, it needs dirt, cracks or a second version.
- **One-line loops:** everything after the colon of `for i in 8: line.append(point(i)); s.tube(line, 0.1, "rope")` belongs to the loop, so that draws eight tubes, each a bit longer. (It cost two yurts 119,000 triangles each, and slipped into walls, bridges and huts too.) What comes after the loop goes on a line of its own. `python3 tools/check_one_line_loops.py` finds them; run it before you push.

## Looking and testing

```
godot --path . --script res://tools/buildings/sheet.gd -- style=teahouse seeds=1-6 place=crag out=/tmp/a.png      a picture
godot --path . --script res://tools/buildings/sheet.gd -- dock=cliff seeds=2 out=/tmp/d.png                       a dock, with its dolphin

godot --headless --path . --script res://tests/buildings_fit_qa.gd -- seeds=1-4 'order={"place":"marsh"}'         does anything grow through anything?
godot --headless --path . --fixed-fps 60 --script res://tests/buildings_qa.gd -- lane=0 tall= seeds=1-4          can Casey get everywhere?
godot --headless --path . --fixed-fps 60 --script res://tests/buildings_docks_qa.gd -- seeds=0-3 berths=1        does a dolphin fit?
godot --headless --path . --fixed-fps 60 --script res://tests/buildings_doors_qa.gd                              doors, bells
godot --headless --path . --fixed-fps 60 --script res://tests/buildings_knock_qa.gd                              does it break properly?
godot --headless --path . --fixed-fps 60 --script res://tests/stump_house_qa.gd                                  doors, bouncy beds, panes: a whole house made with `own`
```

| File | What's in it |
|---|---|
| `building_maker.gd` | orders, styles, floors, roofs, walls: how it all goes together |
| `pieces.gd`, `goods.gd`, `place_pieces.gd` | the box of parts; what shops sell; parts only some places need |
| `places.gd` | what the ground and weather do to a building |
| `rock.gd` | stone huts, cliff fronts, tunnel houses, jadeite |
| `harbour.gd`, `downdraft.gd`, `berth_signal.gd` | sky docks; the wind off a dolphin's wings; red and green smoke |
| `boardwalk.gd`, `ledge.gd`, `swim_dock.gd`, `frog_hut.gd` | walks on posts, decks on a rock face, docks to climb out of the honey on, the frogs' own houses |
| `trestle.gd`, `covered_bridge.gd` | a bridge on legs, a bridge under a roof (the rope one is `scripts/props/rope_bridge.gd`) |
| `rampart.gd`, `paving.gd`, `terrace_wall.gd` | town walls, gates, corner towers; streets, sidewalks and squares of real slabs; walls that hold a terrace up |
| `far_town.gd` | a town as you see it from far off, in one piece |
| `stall.gd` | market stalls: `STALL.put(parent, place, {"trade": "greens", "seed": 2, "name": "STICKY FINGERS"})`; sockets `seller` and `buyer` |
| `joins.gd` | bridges between buildings, and strings of lanterns, flags, prayer flags, cloths, ropes, washing or bells (`string(MAKER, a, b, "bells", seed, order)`) |
| `building_body.gd`, `stir.gd`, `swing_door.gd` | breaking, sliding snow, swinging, doors |
| `shape.gd` | the drawing kit |
