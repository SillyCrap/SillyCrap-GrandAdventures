# Lantern Pass and Wind-Bell Fortress

Stops 9 and 8½ of the [world route](WORLD_ROUTE.md): the saddle between the two mountains, with the last inn before the cold, and the crag that looks down on it.

> "Lantern Pass, where every lantern is a wish. And every wish, it turned out, was for more lanterns."

> "Wind-Bell Fortress. Built by cows, run by cows, and defended by a great many bells. Nobody has ever sneaked up on it. Twice."

## Why it's there

The town used to be crammed on two shelves in the forest valley, with the fort in the monks' garden, looking *up* at the pass it was guarding. Now both stand where a pass and a fort would: the road from the valley climbs into the
saddle at 92 m, goes through one gate, along one street and out by the other. There's nothing after it but the Spires, so everything is the last of something: the last warm bed, the last warm mug, the last warm anything.

The wind comes over the saddle from the west and has taken the rock away on that side, all but one piece that wouldn't go. That's the crag. The cows got there first, or the wind got tired.

An ice stream comes off the pool behind the inn (108 m), under three small bridges and down through the town in two frozen steps, and goes into the rock in the hollow at the crag's foot. It comes out again
lower down, in the monks' forest, warm. Nobody up here believes that.

## The way through

| | Where (x, z), height |
|---|---|
| The road up from the valley, past the ridge outpost | (-132, -538), 92.4 |
| **The West Gate** | (-121.4, -548.4), 94 |
| The street, over the ice stream, past the Wish Office | (-119 to -83, -550 to -561), 94.6 to 98 |
| **The square**, where they let the wishes go; the tea fire | fire (-97, -551.2), 96.9 |
| **The East Gate**, and Gomez a few steps behind "last warm anything", with a fire of his own | (-75.6, -564.4), 99.3; fire (-69.9, -568.1) |
| On to the Spires | (-60, -567.5), 101 |

Off it:

- **The lane over the street** (103), up the stairs in the middle; the hat finder, Tso, Auntie Lu, and a plank to the tea house that went up.
- **The top** (109), up another stair: the inn, the pagoda with the light in it, the pool the stream comes from.
- **The hoofway**: from inside the West Gate round three sides of the crag to the fort (112). Wide enough for a cow with crates to be overtaken. On the outside.
- **Carl's Quiet Terrace** (107), outside the ramp's last bend, right under five hundred bells.
- **The wish ferry**: a basket under a bunch of lanterns, from the square to a gap in the fort's battlements and back. It waits for you, and it comes if you stand at the other end.
- Two ways out that aren't on any sign: behind Auntie Ginger's, and up the gully behind the inn. Where they go is for whoever finds them.

Old saves wake up at the new fires. Whoever saved at Lantern Pass wakes up where they were: that's the monks' fire now.

## Who's about

The six of Lantern Pass and the ten cow folk of Wind-Bell are the ones who've always been there, with their names, their jobs and what they always said ([the cow folk](WIND_BELL_COW_FOLK.md)). New ones go by what they do until the owner names them:

- **The Wish Clerk**, at lunch since spring. Current wait: forty years.
- **The Front of the Queue**, a badger who's been there since he was a cub. There's no back of the queue.
- **The Wish Critic**, by the wish posts. He's seen them all. Hit a post and it sends one up; he'll tell you about the spelling.
- **The Tea Keeper**, who went up with the tea house.
- **Two sliders** on the frozen stream, down and back up and down.
- **The Gate Guard**, who's guarding it from the outside.
- Everybody in the fort is as deaf as a post, and nobody's told them. Ring the great bell and they'll answer the door.

And what there is to do and to hit: five wish posts; the great wind bell (run into it; it enjoys it); snow guns on the wall; a bell stall and a bell for every wind; lanterns made of ice; the smoke stall ("smoke signals"); a bed with a view, at half price;
a hat board; the crate of wishes returned to sender.

## Its files

- `scripts/world/saddle_land.gd`: the ground, the stream and the crag's shape. Baked: `tools/land/bake_saddle.gd` makes `assets/land/saddle.res`, `tools/land/open_mountain.gd` makes the room for it in the high mountain.
- `scripts/world/saddle_place.gd`: puts it into the game (`HighMountain/Saddle`). It's always there: it's small.
- `scripts/world/lantern_pass.gd`: houses, gates, walls, bridges, paving. `pass_lights.gd`: every lantern, the posts, the ferry, the tea house. `pass_yard.gd`: what stands about. `wind_bell.gd`: the fort. `saddle_folk.gd`: who lives there.
- `tools/land/sculpt_saddle.py` and `.gd`: the crag, `assets/models/saddle/*.res`. How to run them is at the top of both. Do it again if the ramp, the crown, the terrace or the ground there changes.
- New in the kits: `scripts/buildings/rampart.gd` learnt gaps, landings and standing on a cliff's edge; `joins.gd` strings of bells; `scripts/land/features/streets.gd` (streets that meet and share a level, [README](../scripts/land/README.md));
  `scripts/props/lantern_sky.gd` (hundreds of lanterns adrift, moved on the graphics card), `wish_float.gd` (the ferry), `wish_post.gd`, `snow_gun.gd`.
- The old fort's and the old terrace's scripts (`scripts/wind_bell_fortress.gd`, `scripts/carl_quiet_terrace.gd`) stay as files: the mountain's bake and the forest's planting still ask them where they stood. The game doesn't build them any more.

Changed the ground, or moved or turned a house? In this order:

```
godot --headless --path . --script res://tools/land/bake_saddle.gd
godot --headless --path . --script res://tools/land/open_mountain.gd
```

The test says so if you forgot: `tests/lantern_pass_qa.gd -- part=ways|more|doors|ferry|bells|folk|edge|rest`.

## Open

- The Monk Forest and its hot spring, on the shelves the town left ([route](WORLD_ROUTE.md), build step 4): next.
- Names for the new residents, if the owner wants them named.
- A look on a real phone.
