# The farm terraces

East of [Lantern Town](lantern-town.md) on [the way up](WORLD_ROUTE.md): the sunny side of the mountain, with water to spare. Carl's people live here, the cow
folk: a dairy, a barn, stepped fields behind dry-stone walls, a lake above it all that keeps the whole hill wet. The picture it comes from:
`assets/concept_atlas/carl_terrace.jpg`. (Carl's own quiet terrace is somewhere else, up the mountain: [carl-quiet-terrace.md](carl-quiet-terrace.md).)

| What | Where |
|---|---|
| Ground, lake, gorge, stream, lanes | [farm_land.gd](../scripts/world/farm_land.gd): made with the land tool. Numbers at the top: `EDGE`, the yards (`DAIRY`, `BARN`, `TOP`, `LOW`, `HIGH`, `KNOLL`, `LANDING`, `LOOKOUT`: middle, size, height), `LAKE`, `GORGE`, `STREAM`, the lanes, `FIELDS` |
| The stepped fields' walls | [field_walls.gd](../scripts/land/field_walls.gd), the land tool's `fields`: any hill, cut in steps that follow it round, a dry-stone wall along each |
| What grows | [farm_fields.gd](../scripts/world/farm_fields.gd): rice where it's wet at the bottom, vegetables, hay, clover |
| Dairy, barn, houses, pavilion, flume, rope bridge, fences, gate, dinner bell | [farm_place.gd](../scripts/world/farm_place.gd), built by `scripts/level.gd` as `level.farm`; `made["Barn"]` and so on |
| Who lives here | [farm_folk.gd](../scripts/world/farm_folk.gd); the snoring is [farm_snore.gd](../scripts/world/farm_snore.gd); sounds: `tools/sounds/farm.py` |

Ways in: over Lantern Town's stone bridge and up the lane to the dairy; over its wooden bridge to the low house. From the barn a lane goes up through the
fields to the top yard, stairs to the pavilion on its knoll, the rope bridge over the gorge, and from the landing on the far side one path to Cloud Dock along
the cliff and one to the lake and its lookout. Checkpoints: in the dairy's yard and at the lookout, both with room for five.

The water is one river: the lake (32.3 up) leaves by the gorge and comes over the cliff behind Casey's tavern; a ditch through its rim (`LEAT`) and a tall
flume on trestles take some of it to the top of the farm, where it falls eight metres into the stream,
which runs down through the fields and under Lantern Town's bank into the same river.

What goes on:

- **Cow tipping.** Dozy Lu, Big Nap, Sister Snooze and Five More Minutes sleep standing up in a row on the top yard. Run into one, or butt her: she goes over
  stiff as a board, and from the right side they go like dominoes. The last one down pays whoever pushed (their own purse, once a day). Then they get up.
- **The dinner bell.** Everybody who's awake drops everything and comes running. There's no dinner. They won't fall for it twice in a row.
- **The leaky delivery.** Butter Bean carries water from the well to the barn, all day. The buckets were his grandfather's. So were the holes.
- **The haystack snores.** That's Brother Bo.
- The penguin still lives by the lake, and goes for a paddle when it thinks nobody's looking.

Test: `tests/farm_terraces_qa.gd` (`part=ways`, `more`, `edge`, `tip`, `rest`), `tests/tarn_shore_life_qa.gd`, `tests/world_water_contact_qa.gd`.

If you change its edge or the ground near it: `tools/land/lower.sh godot` (the slopes round it are sculpted to meet it), then the test's `part=edge` and `tests/land_joins_qa.gd` (seconds: is there ground on
both sides of every border, at the same height).

Still to do: the old overlook's water race (a gate you work, a float that goes with the water) comes back on the flume; side quests SQ (The Leaky Delivery,
Below the Spillway, Wrong Stair Home) are still concepts; a look on a real phone.
