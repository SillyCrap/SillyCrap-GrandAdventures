# The Honey Bog

Where the river ends. Honey leaks out of the bee cave into it, and everybody who lives there breathes it all day. Warm, green, no snow.
It replaces the old bog, Willow Bank Village and the Wax Weigh House (their people live here now).

| What | Where |
|---|---|
| Ground, lake, willows, reeds | [bog_land.gd](../scripts/world/bog_land.gd): made with the land tool. Numbers at the top: `BOX`, `HONEY` (the lake's surface), `PAGODA`, `TEAHOUSE`, `LANE` |
| Boardwalks, frog houses, old buildings, docks | [bog_town.gd](../scripts/world/bog_town.gd): lists called `WALKS`, `HUTS`, `HOUSES`, `OVER`, `DOCKS`. Add a line, get a building. `made["LazyHut"]` is what came of it |
| A frog's house | building style `"frog"`: [frog_hut.gd](../scripts/buildings/frog_hut.gd) (`lounge()` and `tea_stand()` are for anywhere) |
| Docks for swimmers | [swim_dock.gd](../scripts/buildings/swim_dock.gd): a ramp that goes down into the honey |
| The cave's mouth | [bog_cave.gd](../scripts/world/bog_cave.gd), sculpted by [sculpt_cave.py](../tools/land/sculpt_cave.py) |
| Haze | [honey_haze.gd](../scripts/world/honey_haze.gd): it comes out of the cave. `breath(0..1)` |
| The sneeze | [bog_sneeze.gd](../scripts/world/bog_sneeze.gd): `sneeze_now()` |
| The Ralphs | [frogs.gd](../scripts/world/frogs.gd): one line each in `_who()`. Six more with names and jobs are in `folk.gd` |
| Sounds | `SOUNDS` in [honey_bog.gd](../scripts/honey_bog.gd), recordings in `assets/audio/bog/` |

Rules from the owner (Dec 22 and 23): many Ralphs, not just one. Rolled honey weed, never pipes. No boats: frogs are their own boats.
The buildings should look like something a Ralph would live in. The golden pagoda in the middle is going to be the way into the first
dungeon: its doors stay shut until the dungeon's been worked out.

Getting about: every boardwalk is about a metre over the lake. Whoever falls in climbs out at a dock's ramp or on the bank. The
checkpoint's by the road in, and another is beside the mouth of the cave.

Tests: `tests/honey_bog_qa.gd` (`part=ways`, `edge`, `cave`, `rest`), `tests/bog_frogs_qa.gd`, `tests/bee_cave_threshold_qa.gd`.
A picture and what it costs to draw: `tools/qa/honey_bog_view.gd`.
