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
Two pendulums, one hung in the other. Nothing plays a bell: it sounds when the clapper meets the bronze, as loud as they meet. Butt it, run into it, charge it (you're the one who stops), jump at it. The first time somebody comes up to each of the three, a bee gives it a push for them; all three rung since you came in, and they say so with a run of notes (`notes == 7`: the place to hook a show in, BEE-CLOUD-FOLK).

## Tests
`tests/bee_city_qa.gd -- part=place|walk|bells|bees` (run them side by side), and through the real game `bee_latis_walk_qa`, `bee_latis_honeycliff_qa`, `fun_clouds_qa`, `bee_latis_cloud_wrap_qa`.

## Not yet
Quests and shops that do something ([concepts](town-side-quests.md)), the Queen coming to show you in, honey you can get stuck in here, a turning wind wheel, the clouds' show. Not measured on a real phone.

The old study of the city (`scenes/grand_bee_latis_overlook.tscn`, `scripts/grand_bee_latis_overlook.gd`) still opens, but nothing in the game uses its houses; the keepers' stair and the old gate still take a few helpers from it.
