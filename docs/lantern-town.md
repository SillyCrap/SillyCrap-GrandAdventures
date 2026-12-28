# Lantern Town

Stop 4 on [the way up](WORLD_ROUTE.md): where the valley road meets the mountain and the snow starts. Casey's town: a square, a canal street, and a
tavern that's as tipsy as its landlord, under a waterfall. The pictures it comes from: `assets/concept_atlas/lantern_town.jpg` and `casey_tavern.jpg`.

| What | Where |
|---|---|
| Ground, the river and its falls, the mill stream, roads, bridges | [lantern_land.gd](../scripts/world/lantern_land.gd): made with the land tool. Numbers at the top: `BOX`, `EDGE` (where it's let into the old land), `CRAG`, `YARD`, `BENCH`, `LEDGE`, `HILL`, `RIVER`, `STREAM`. `water_y(at)` is how high the water is |
| Houses, the pagoda, the West Gate, streets, the humpbacked bridge | [lantern_town.gd](../scripts/world/lantern_town.gd): lists called `HOUSES`, `PAGODA`, `WEST_GATE`, `SQUARE`, `CANAL_STREET`, `LITTLE` (the footbridges). Add a line, get a building; `made["MilkBar"]` is what came of it |
| Casey's corner | [lantern_tavern.gd](../scripts/world/lantern_tavern.gd): two leaning houses, the deck over the pool, the overhang above them (`tools/land/sculpt_overhang.py`), the flume, the still and the rope bridge. The wheel is [lantern_wheel.gd](../scripts/world/lantern_wheel.gd): the flume pours on it and it turns |
| Market stalls, the pagoda's court, the lookout, everything standing about | [lantern_yard.gd](../scripts/world/lantern_yard.gd): `STALLS`, `THINGS`, `LANTERNS`. `seller("honey")` is where that stall's keeper stands (`scripts/folk.gd` asks) |
| All of it together, the pots to smash, the snowman, the frozen pond | [lantern_place.gd](../scripts/world/lantern_place.gd), built by `scripts/level.gd` as `level.town` |
| Who lives and works where | `scripts/folk.gd` (`CAST`, `PATHS`, `ROUTINES`), the honey wagon's round in `scripts/props/honey_patrol.gd` |

Ways in: up from Jade Valley through the West Gate; down the big steps from the old terrace; over the stone bridge from the farm terraces, or the
wooden one by the falls. From the square: over the humpbacked bridge and down Canal Street to the lookout; up to the pagoda on its crag; along to
Casey's and down the river track. Over the canal, steps go up to the top row of houses, and a track behind them finds the frozen pond.

The water: the farm's gorge feeds the river ([farm terraces](farm-terraces.md): the lake up there drains into it) (`scripts/river.gd`: only the spring and the drain at the far end are left of the old
one), it comes over the cliff behind the tavern, round the east side and off the edge by the lookout. The mill stream leaves it below the tavern,
goes under the humpbacked bridge and along the canal, and comes down its own falls.

The pieces fit together by heights: the square is 0, the tavern's yard `YARD`, the terrace at the top of the steps 2.4, the farm road 3. The old land
joins on at the edge (`_meets`), and `scripts/terrain.gd` knows about the piece through `SET_IN`.

Test: `tests/lantern_town_qa.gd` (`part=ways`, `hill`, `doors`, `edge`, `rest`).
Still to do: the terrace at the top of the steps is still the old one; its own sounds; Granny Ram's shrine; Professor Spruce's three honey slugs in the
tavern (TAVERN-GAG-01); The Bell With No Rope under the lookout.


**Owner decision (Dec 28):** Lantern Square and the West Gate are kept open without the former two Gomez and Hero Belton statues, plinths, plaques or statue-only collision. The duplicate small terrace meditation statue is also retired; the authentic separate Goat Shrine centerpiece, worship scene, offerings, lift, and routes stay intact as a separate offering shrine. The single meditating Stiffles sculpture now belongs in Stiffles Monk Forest near Three Lantern City, per the owner's correction. No character models, shared materials or Medusa story victims are removed. The earlier isolated monument-material review is historical evidence, not a current live fixture.
