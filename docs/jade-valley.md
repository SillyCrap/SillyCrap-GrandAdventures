# Jade Valley

Stop 3 on [the way up](WORLD_ROUTE.md): the walled town on the only flat ground, with the river round it. The first town: folk, shops, things to
play with. Mild and green, with snow only up on the cliffs. It replaces the old city, its North Ward and its Play Court.

| What | Where |
|---|---|
| Ground, river, the 38 m waterfall, roads, the hill | [jade_land.gd](../scripts/world/jade_land.gd): made with the land tool. Numbers at the top: `BOX`, `WALL` (the corners of the town wall), `TOWN`, `HILL` (how high its three ledges are), `RIVER`, `SPRING` |
| Town wall, gates, houses, streets, square | [jade_town.gd](../scripts/world/jade_town.gd): lists called `HOUSES`, `GATES`, `GATE_STREET`, `MARKET`, `SQUARE`, `PLAY`. Add a line, get a building. `made["NoodleShop"]` is what came of it. `yards()` digs a level yard for each house on the hill |
| Market stalls, playground, everything standing about | [jade_yard.gd](../scripts/world/jade_yard.gd): `STALLS`, `TOYS`, `THINGS`, and `FIRE_AT` (the checkpoint) |
| All of it together | [jade_valley.gd](../scripts/world/jade_valley.gd), built by `scripts/valley.gd` |
| The wall itself | [rampart.gd](../scripts/buildings/rampart.gd): you can walk all the way round on top. The south-east tower's a lookout you can climb |
| Slide, seesaw, roundabout, swings | [scripts/props/play/](../scripts/props/play/): they all work, for players and townsfolk. Land on one end of the seesaw and whoever's on the other goes up in the air |
| Who walks where | `scripts/walking_routes.gd` (`GATE`, `GARDEN`, `MARKET`, `ROUND`, `SLIDE`), people in `scripts/folk.gd` and `scripts/mountain_locals.gd` |

Ways in: down the pass from Lantern Town and over the stone bridge to the East Gate; from the bog by the West Gate; round the back by the garden
and the North Gate; and the Water Gate to the quay. A wooden bridge goes from the river road to the garden side, and stone stairs go up the hill
to a little pavilion with a view.

The pieces fit together by heights: the town's floor is `TOWN`, the wall walk is 5.4 m over it, the hill's ledges are `HILL`. The old land joins
on at the edge (`_meets`), and `scripts/terrain.gd` knows about the piece through `SET_IN`.

Test: `tests/jade_valley_qa.gd` (`part=ways`, `doors`, `walls`, `edge`, `rest`), and `tests/playground_qa.gd` for the toys.
Still to do: more townsfolk at the stalls and on the quay, its own sounds, mist at the falls, the railway's tunnel in the goods yard.
