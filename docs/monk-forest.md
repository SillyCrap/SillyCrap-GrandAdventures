# The Monk Forest

Stop 8 of the [world route](WORLD_ROUTE.md): between Three Lantern City's West Gate and the climb to Lantern Pass. Old trees, a gorge with a moon bridge over it, halls on two terraces, a hot spring, and sixteen monks who look like somebody you know.

> "The Monk Forest. A place of silence, reflection, and one very large sign about it."

## Why it's there

The ice stream that goes into the rock up at [Lantern Pass](lantern-pass.md) comes out again here at the foot of the crag, hot. Nobody can say what it met on the way. That's the bath. It runs over at the front, down two small falls into a gorge it has
cut twelve metres deep, under the bridge, past the big one, and over a lip into the mist. Warm water keeps the gorge green; ten steps up it's winter.

The trees are older than the monks, the monks are older than the city, and the city is louder than all of them. So the first thing after the gate is a sign that says QUIET, and a gong right behind it.

## The way through

| | Where (x, z), height |
|---|---|
| The city's West Gate road, and the monks' own gate | (-55, -404) to (-63.8, -408.6), 68 |
| **The yard**, the tea fire under a giant golden tree, the censer (don't stand too close; or do), the sign and the gong | fire (-78.4, -429.2), 70.3 |
| **The moon bridge** over the gorge | (-94.6, -431.4) to (-110.8, -436.5), 71 |
| On to the ridge road, the dolphin dock's turning and Lantern Pass | (-138, -447.6), 76.6 |

Off it:

- **The stairs** from the yard to the Hall of Sitting Still (79) and on both sides up to the top terrace (84.5): the pagoda, the library ("mostly recipes") and the cells ("naps, advanced").
- **The gallery** east from the hall to the evening bell (78). Once for supper, twice for bed, three times for "who keeps ringing that".
- **The bamboo**, from the bell down to the clearing where **the one big meditating Stiffles** sits (73). Along the way, wisdom, cut in stone.
- **Two paths from the city** come up through the trees: one from the high street, one from the park.
- **The bath** (77.5) at the crag's foot, past the hall's west side. Towels: ask the rat.
- **Down into the gorge**: stairs from the yard, along the water, under the bridge, over three flat stones to **the giant stone goat** in his niche, and out to the end of the path, where a sign tells you what's next.

Old saves from the forest's first fire, and from Lantern Pass before it moved, wake up at the monks' fire.

## Who's about

Owner, Dec 30: "The monks should be basic versions of Stiffles and Larry ... just strip them of their clothes and put robes over top." So that's what they are: eight goats and eight llamas on the pets' own models, without hat, bell, scarf and luggage, in robes made to measure
(`tools/art/dress_monks.py`, worn by `scripts/visual/monk_wear.gd`). Brothers are in orange, novices in cream, the teacher in red. The four who sit round the spring in the city's park wear them too.

- **Brother Jun** floats. Poke him and he doesn't. **Sister Mei** minds the censer. **Novice Cloud** counts the stairs, loses count, starts again.
- **Brother Pine** sweeps the leaves together with the broom in his teeth; the wind (or you) sweeps them apart. **Brother Moss** keeps the sign up.
- **The Teacher** teaches sitting still. Three pupils; one's asleep, and he's top of the class.
- **The Statue Champion** hasn't moved since spring. Covered in chalk, holding his breath, not a statue.
- **Three bathers**, and **the Towel Monk**, a rat, who's sure all of it is towels.
- **The Quiet One and the Other Quiet One** by the big Stiffles. **The Pilgrim**, a llama, who's walked nine hundred miles to be here and left the stove on.

Everybody shushes you, louder than you were. They go by what they do where the owner hasn't named them.

## Its files

- `scripts/world/monk_land.gd`: the ground and the water. Baked: `tools/land/bake_monk.gd` makes `assets/land/monk_forest.res`; `tools/land/open_mountain.gd` makes the room for it in the high mountain.
- `scripts/world/monk_place.gd`: puts it into the game (`HighMountain/MonkForest`), always there. `monk_halls.gd`: houses, walls, bridge, paving. `monk_grove.gd`: what stands and hangs about. `monk_folk.gd`: who lives there.
- `scripts/world/monk_forest_guru.gd`: the big Stiffles. His model is the owner's own (`assets/models/props/stiffles_guru.glb`), brought down from 48,000 triangles to 14,000 with the lost detail baked into a normal map (`tools/art/refine_model.py`).
- The stone goats and the giant one are cut from the same model, the turtle from the Bee Cave's: `tools/land/cut_stone_figures.gd`.
- The old trees: `tools/land/sculpt_old_tree.py` and `.gd`, leaves by `tools/land/paint_old_leaves.py`, planted by `scripts/land/old_trees.gd`.
- New in the kits: `scripts/buildings/moon_bridge.gd`, `scripts/props/quiet_gong.gd`, `scripts/props/wild_hive.gd` (no honey pots: [those are counted](../scripts/finite_honey_sites.gd)).
- The old forest (`scripts/snow_city.gd`, `snow_city_plan.gd`, `monk_pine_components.gd`) stays as files: old tests still ask it things. The game doesn't build it any more. The fox quest's survey and its mirror forest use the new one.

Changed the ground, or moved or turned a house? In this order:

```
godot --headless --path . --script res://tools/land/bake_monk.gd
godot --headless --path . --script res://tools/land/open_mountain.gd
```

The test says so if you forgot: `tests/monk_forest_qa.gd -- part=ways|more|things|folk|edge|rest`.

## Open

- Names for the monks who haven't any, if the owner wants them named.
- A pin on the painted map (with the map's own overhaul).
- Something on the giant goat's horn. A hive, probably.
- A look on a real phone.
