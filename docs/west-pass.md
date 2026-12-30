# The West Pass, and the weather of the lower world

Owner, Dec 29 (with a photo of the road by Dusty's camp): "Some texture got misses. Areas between spots you rebuilt. Make sure we are making snow zones and
non-snow zones make sense. If we have to change environments to make them blend better than we can." And: "you are free to change and move things around if needed".

## One weather

`scripts/land/climate.gd` says how cold it is at any spot of the lower world (z -240 to 110), 0 to 1, from its height, the valley it's in and the sun. Every piece of
land there asks it (`"climate": true` in its order), so nothing changes at a border: not the snow, the grass, the mud, the plants, the stone or the moss on it.

| Where | |
|---|---|
| Lantern Town, Ice Canyon, Cloud Dock | snow |
| Jade Valley, Honey Bog, the bee cave's bank | green, never any snow on the ground |
| Farm terraces | green below, thaw on the top terraces, snow on the cliffs: the sunny side |
| Lantern Town's deep south valley | thaw, then green, towards the valley city |
| West Pass | from the one to the other in about fifty metres of road: packed snow, thaw and mud, grass and ferns |

Change its numbers there and nowhere else, then run `tools/land/lower.sh` (the lower slopes' bake and the ground's shader read the same file).
A new place in the lower world: `"climate": true`, and leave `snow` and `green` alone. (Higher up, above z -240, the high mountain has its own.)

## The pass

- `scripts/world/pass_land.gd`: the ground, set into the world like the towns (terrain.gd, SET_IN), planned in about three seconds. It comes to meet Lantern Town and Jade Valley; the lower slopes come to meet it.
- `scripts/world/pass_place.gd`: what stands on it. The lantern posts are `west_pass_guides.gd`'s, the camp `dressing.gd`'s, the boarded-up hut in the hollow `old_hollow.gd`'s, the snow creatures `lowland_snow_road.gd`'s.
- The road is a real one now, worn into the ground, with old stone steps where it's steep. (Before, a strip of gravel was laid over the snow: `worn_path.gd`, taken out with its test.)
  `valley.gd` has the same line for whoever asks where it goes (`WEST_ENTRY`, `TRAIL`, `public_trail()`): change both together. Two stretches have to stay where they are, for the snow creatures: (-42, -3.5) to (-53, -8) to (-61, -18).
- A brook starts in the snow opposite the camp, runs down the left of the road and into Jade Valley's river (`jade_land.gd`, BROOK).
- The camp has rock behind it. The way to the old hut goes off through a gap in the rock, and you don't see the hut from the road. It was Medusa's; she's moved ([where](medusa-hollow-art.md)) and left a note.
- The goat shrine's old rock pillar north of the camp is gone (the shrine is up on the high mountain now).
- No region cache for it yet (`scripts/land/cache/`): it's planned as the game starts, like any land without one.

Test: `tests/west_pass_land_qa.gd` (`-- part=ways|edge|weather`); `weather` also looks for hard edges of snow along every border in the lower world.
