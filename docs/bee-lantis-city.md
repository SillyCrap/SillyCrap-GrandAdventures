# The city of Bee-lantis

What stands inside the ring of peaks. How you get in: [queen-cave.md](queen-cave.md#the-gate-to-bee-lantis). The sky, the clouds, the ring and who may see it: [bee-latis-honey-sky.md](bee-latis-honey-sky.md). What the owner wants it to be: "Bee-lantis" in the [design bible](DESIGN_BIBLE.md): holy, grand, hidden; full of little bees, **one** Queen (the Tiny Bee Queen of the cave), nobody from the mine.

All places below are in the city's own metres: the middle of the keepers' cave mouth is 0, -z goes into the city.

| What | Where it's made |
| --- | --- |
| The rock: one great floating island in three terraces, eight small ones, wild comb hanging underneath | `tools/land/sculpt_isles.py DIR`, then `sculpt_isles.gd` → `assets/models/bee_isles/*.res` (never by hand) |
| Walls, rails, stairs, paving, bridges, basins and streams of honey, and who lives where | `scripts/world/bee_city.gd` |
| How a hive, a comb tower, the palace, the city gate, a hump bridge and the lookout are drawn | `scripts/world/bee_homes.gd`, with the building maker's kit |
| The little bees | `scripts/world/bee_folk.gd`, `shaders/bee_folk*` |
| The bells | `scripts/props/great_bell.gd` (use it anywhere: `build(where, {"note": 1.0})`) |
| Their sounds | `tools/sounds/bees.py` → `assets/audio/bees/` |
| Putting it together, light, who can see it | `scripts/bee_latis_arrival.gd` |

The floors (`bee_city.gd plan()`): square -5.77, middle terrace -2.20, palace terrace 1.60. `level(x, z)` gives the floor at a spot. If you move a house, move its cylinder in `bee_folk.gd HOUSES` too (the bees fly round those), and run the test.

## The bees
Two flocks, both drawn in one go each. **Traffic** (320 on a PC, 80 on a phone) is flown by the shader along `lanes()`: up and down between hives, basins and islands. **Townsbees** (46, phones 37) each have a place and a job in `JOBS`: guards with spears, sweepers, honey stirrers, lamplighters, bell ringers, a post bee, some with a smoke, some asleep. They look round at whoever comes near; up to three get curious and tag along; stand still a while and one sits down on your head. Walk at them and they make way, run into them and they go head over heels with a squeak and come back. No collision, no saves, no quests: every player's machine flies its own.

## The bells
Two pendulums, one hung in the other. Nothing plays a bell: it sounds when the clapper meets the bronze, as loud as they meet. Butt it, run into it, charge it (you're the one who stops), jump at it. The first time somebody comes up to each of the three, a bee gives it a push for them; all three rung, and the clouds dance.

## The clouds that look like somebody
`scripts/world/cloud_folk.gd` is one of them, `scripts/world/cloud_show.gd` what they get up to. Their shapes are grown out of the characters' own models by `tools/land/sculpt_cloud.py` (balls on balls, run together), and hang on the same bones, so every move a character has, their cloud has: `act(["run"])`. The body is one lump; round it stand some two thousand wisps, squares that always look your way, and only the ones round the edge show: that's what makes it soft and leaves the face clear. `burst()` blows one apart, `gather()` brings it back.

* **A new character to play?** Add the model to `WHO` in `cloud_folk.gd` and its name to the list at the end of `sculpt_cloud.py`, then run the three lines at the top of that file. `tests/cloud_show_qa.gd` says so if somebody's missing.
* Left to themselves: the goat and the llama butt heads, the Ralph laughs himself over, the dolphin swims round.
* `jumped(who, fast)`: somebody's come down on the big cloud. `perform(with)`: the dance, about 20 seconds, with whoever's playing in it. The first time there's honey on the square when it's over.

## The honey

What it looks like is in `bee_city.gd` (`_honey`), what it does to you in `scripts/world/bee_honey.gd`.

* **Basins** are ordinary pools (`Liquid.pool`): wade, splash, leave dents, come out dripping.
* **Falls** come down on whoever stands under them. Up to three each are handed to `shaders/honey_fall.gdshader` (`shoulders`: the top of their head and how broad they are); it bulges round them and opens in front, from the chin down.
* **Streams** count as honey (`Liquid.sea`) and take you along at 0.75 m/s, as far as the next little bridge. You can always walk or jump out.
* **Fountains** (`TAPS`, drawn by `HOMES.tap`): a rope of honey out of a golden hive into a pan in the floor. The rope is `Liquid.pour()` (`scripts/liquid/honey_rope.gd`): it swings when you brush past, piles up on your head if you stand under it, stretches after you, lets go, and falls the rest of the way.

**The light.** The city's sun only shines on its own layer, so `bee_latis_arrival.gd` (`_light_up`) puts whoever is inside on that layer as well, and takes them off it when they leave.

## Tests
`tests/bee_city_qa.gd -- part=place|walk|bells|bees|honey` (run them side by side), `tests/cloud_show_qa.gd`, and through the real game `bee_latis_walk_qa`, `bee_latis_honeycliff_qa`, `fun_clouds_qa`, `bee_latis_cloud_wrap_qa`.

## Not yet
Quests and shops that do something ([concepts](town-side-quests.md)), the Queen coming to show you in, a turning wind wheel. Not measured on a real phone.

The old study of the city (`scenes/grand_bee_latis_overlook.tscn`, `scripts/grand_bee_latis_overlook.gd`) still opens, but nothing in the game uses its houses; the keepers' stair and the old gate still take a few helpers from it.
