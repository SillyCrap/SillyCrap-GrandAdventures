# Three Lantern City

Stop 7 of the [world route](WORLD_ROUTE.md): the big one, up the mountain in terraces. Not Lantern Town ([NAMES.md](NAMES.md)).

> "Three Lantern City. It has, at last count, four thousand lanterns. The name was chosen early, and nobody likes to make a fuss."

## Why it's there

The river goes into the rock up in the Spires, and this is where it comes out again: a spring as cold in summer as in winter, which is to say it never freezes. It steams.
Whoever found it first had honey with them. They're still brewing.

From the pool in the park it goes over the lip, twelve metres down over old ledges into a basin (fall in and you get out by the laundry steps), through the town between a quay and a rock face, under the stone bridge, under the town wall, and on down to
[Two Falls Camp](two-falls-camp.md), where it's the running fall.

The town took the ground it could get: the market on the flat by the river, Paper Street on a shelf over it with a wall of its own, the park and the north ward round the spring,
the brewers on the other bank, a row of houses hung on the cliff over them, the upper town, and the temple on the one piece of rock nobody could build on properly.

## The way through

| | Where (x, z), height |
|---|---|
| The road up from Two Falls Camp, round the corner tower | (109, -280), 32 to (134, -336), 46 |
| **The East Gate** | (122, -337.5), 47.3 |
| Main Street, sidewalks on both sides; the market square, the tea fire | (120 to 62, -340), 48 to 50; fire (87.4, -346.9) |
| **The stone bridge** | (59, -346) to (41, -345), 50.4 to 53 |
| The brewers' yard; up the hill | (30, -345), 54 to (0, -384), 62.5 |
| The upper town, and out by the west to Lantern Pass and the monks' forest | (-40, -404), 67 |

Off it:

- **Paper Street** (53.5), from the square up behind it, with the club that isn't there; a second tea fire in the yard beside it. Stairs go up from the end of it to the park.
- **The spring park** (61.5): the pool, the lip, four of the brothers and sisters from the forest sitting by it, saying nothing.
- **The cliff lane** and the lane to **the lookout** (0, -326), over the wall and the gorge.
- **The temple** (67), up its own stairs, with a pagoda. The back stairs go down from there into the brewers' yard.
- To **Cheeks's camp** from the top of the lane, to **the cat docks** from the road outside the gate.

Everybody can walk all of it, and into nearly every house.

## Its files

- `scripts/world/city_land.gd`: the ground and the river. Baked: `tools/land/bake_big_city.gd` makes `assets/land/three_lantern_city.res`, `tools/land/open_mountain.gd` makes the room for it.
- `scripts/world/city_town.gd`: the houses, streets, walls and bridges. `HOUSES`, `BIG`, `HUNG`: name, where, which way, and an order for the building maker.
- `scripts/world/city_place.gd`: puts it into the game. The ground's always there. The houses go up one a frame when somebody comes within 95 metres; until then the whole town is one light thing,
  `assets/land/three_lantern_city_far.res` (`tools/land/bake_city_far.gd`, drawn by `scripts/buildings/far_town.gd`).
- `scripts/world/city_over.gd`: the bridges from house to house. Which ones: `OVER` in `city_town.gd` (the houses leave their rails open for them). The ends are cut to fit (`span`): the houses stand at all angles, and a square bridge puts a corner, with a rail on it, in somebody's balcony.
- `scripts/world/city_folk.gd`: who lives there. `city_life.gd`: who's up to something.
- `tools/land/sculpt_city_fall.py` and `.gd`: the rock the river comes down over and the ice beside it, `assets/models/city_fall/*.res`. How to run them is at the top of both. Do it again if the ground there changes.
- New in the kit ([README](../scripts/buildings/README.md)): `PAVING.walk` (sidewalks), `terrace_wall.gd` (walls that hold a terrace up), `far_town.gd`.

Changed the ground or the houses? In this order, a minute all told:

```
godot --headless --path . --script res://tools/land/bake_big_city.gd
godot --headless --path . --script res://tools/land/open_mountain.gd      # only if the ground, or its border, changed
godot --headless --path . --script res://tools/land/bake_city_far.gd
```

The test says so if you forgot.

## Who's about

None of them has a name of their own yet, so they go by what they do. (The five monks and four sitters come from the forest, with the names they had there.)

- **Twelve keepers**, one to a shop. There's one shop per place ([GLOBAL_ONE_SHOP.md](GLOBAL_ONE_SHOP.md)), and here it's Mountain Paper & Ink, on Paper Street: it sells everybody else's things too, and the map. The others just talk.
- **The doorman** of BOOTS & PANTS. The club moved up to the Spires. Nobody told him to stop, so he hasn't. You're not on the list.
- **The lantern counter**, up by the guild. He's at 3,987. Come near and he's lost count.
- **Eight stall keepers** in Barrel Alley, **two** at the laundry steps, **two** in THE TIPSY GOAT, and everybody under [what there is to laugh at](#what-there-is-to-do-and-to-laugh-at).
- **Twenty-five others**, with somewhere to be.

They sleep when there's nobody within 150 metres.

## What it took the place of

The first Three Lantern City (`scripts/snow_city*.gd`). Its scripts are still there, and still needed: `snow_city.gd` plants the monks' forest until stop 8 is rebuilt (Huli Jing's quest counts the trees),
`snow_city_locals.gd` has the stock of the shops, and Fengxi's board game still has the old town on it (`story/fengxi_tabletop_mirror_review.gd`, on the ground as it was: `high_mountain.gd`, `former_y`).
The old club's empty lookout deck on Paper Street went (`boots_pants_old_turnout.gd`); its tea fire stands in the yard next door. Whoever saved at either of the old fires comes back at the new one.

## What there is to do and to laugh at

- **The spring** (62, -413): an arch as old as the city, with bars in it, two of them bent, from the inside. Over it hang the three lanterns the place is named after. The third one's out. They know.
- **The high bridge** (68, -393) to (48, -378), right in front of the fall, fourteen metres up. It holds two goats, or one yak. It lands on the balconies of the houses on the cliff: from the cliff lane
  you walk straight out on to their fourth floor, and round it, from one house to the next.
- **The honey flume**: from the brewers' vat on the cliff (31, -366) over the river and the roofs into **the fountain** in the square, nearly nine metres a second. You can slide down it. Two regulars at the
  fountain mark every arrival out of ten. FREE HONEY BREW, ONE CUP EACH (WE HAVE LOST COUNT).
- **The rope bridge over the square**, from the top of THE TIPSY GOAT to the top of SNOWDROP NOODLES (the owner's concept picture of the night market has one). NO DANCING on the bridge, or near it. Three of them are
  dancing on it, to whatever the balcony band's playing; when a boot shuts the band up, they stand there and can hear their knees. They press themselves to the ropes to let you by, and whoever they've let by is leading: it's a conga now.
- **Upstairs, without touching the street**: in at THE TIPSY GOAT, up two flights, over the square, down one, and from balcony to balcony all along the south side: wool, noodles, honey buns, THE FIRST ROUND, and over Main Street on the
  covered bridge to the hat shop by the gate. The back balcony of THE TIPSY GOAT goes straight out on to Paper Street: that's how steep it is here.
- **The barrel chain** (28, -357), from the brewers' yard up to the vat: three tubs on two ropes, one goes up as one comes down, and stops for a breath at the top. Get out there. Stay in, and you go over the top like any other barrel, past
  a bell, into the honey flume and down into the fountain. A rat in a treadwheel does the work, and has things to say about what you weigh.
- **Barrel Alley**, along the inside of the town wall: eight stalls that lost their houses when the city moved, washing, lanterns. Mind your head and everybody else's.
- **The balcony band** over the square knows one song. The light sleeper across the street has work in the morning and throws boots. The band keeps them.
- **The angler** on the honey bun shop's roof, with a honeycomb on a line, and three cats.
- **The barrel hill**, up from the bridge: somebody rolls a barrel up. At the top it gets away. Stand in its way there and it's worth three gold, once a day.
- **The water lift** (77, -390), in a slot in the hill between Paper Street and the spring street, eight metres up. No engine: a barrel fills from the spring, under the street, and it's heavier than you, so up you go.
  At the top it's let out and you're the heavy one. Stand in the middle of the floor and it goes; stand on the pad with the paw on it and it comes. Everybody who's on it goes along. Every sixth time it stops half way and thinks about it.
- **The brawl in THE TIPSY GOAT**: you hear it before you see it. Then somebody comes out through the door, over the steps and face down into the snow, gets up, has a word to say about it, and goes back in. Don't stand there. The landlord doesn't allow fighting; that's why he does it himself.
- **The pack dolphin**, round and round over the roofs with a net of barrels under it. One of them leaks. Look up now and then.
- **Honey off the eaves** of the brewhouse, the honey bun shop and the two inns: it's warm, so there's no snow where it comes down.
- **The laundry steps** down from the quay (57, -360): also the way out of the river, if you've fallen in.

Files: `city_sights.gd` (the spring, the high bridge, the laundry steps, the smoke), `city_brewery.gd` (vat, flume, fountain), `city_yard.gd` (Barrel Alley, the strings of lanterns; purple ones only from Paper
Street up), `city_life.gd` (who does what), `scripts/props/play/flume.gd` (any slide), `scripts/props/water_lift.gd` (that lift, for anywhere with water at the top), `scripts/world/pack_dolphin.gd` (for any town), `scripts/world/old_stone.gd` (any model as an old stone statue).

## What it costs a phone

In the phone renderer, on a PC, with the mountain round it (Dec 30; nobody has tried it on a real phone yet): the market street 722,000 triangles, the square 682,000, over the stone bridge 680,000, Paper Street 555,000. It
was 1,000,000 to 1,180,000 before the houses got lighter on phones and before what's behind them stopped being drawn (`scripts/buildings/README.md`, "What it hides"). The aim is 600,000. What's left is mostly
the four or five houses you're standing between.

## Not built yet

A barrel lift up from the brewers' yard, rails along the cliffs. See [the checklist](WORK_CHECKLIST.md).

Tests: `tests/three_lantern_city_qa.gd` (`-- part=ways|more|high|lift|doors|edge|rest|fun|life`).
