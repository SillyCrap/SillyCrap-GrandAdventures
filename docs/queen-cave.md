# The Queen Bee's cave

Stop 2 of the overhaul, below the Honey Bog. An old hall under the mountain, about 90 m across and up to 33 m high, half drowned in honey, with a turtle asleep on his back in the middle and the Queen living on his belly. Comb is rare in this world; honey is mostly **smoked**. So this isn't a hive full of comb, it's where the best honey anywhere is cured, rolled, smoked and hoarded. It's **dark**, as a cave is: what light there is comes from honey-jar lanterns on ropes from the roof, the fire bowls, and one shaft of daylight.

Everything here is ready for a first draft of the story. **Nothing below decides what the story is**: it says what's standing where, what it's called and what already reacts.

## Where things are

All places are metres from the middle of the hall, `Valley.CAVE` = (-181, -58.5, -204) in the world: x east, y up, z south. `cave_chamber` (node `BeeCavern`) stands there without a turn, so these are also its local coordinates.

| Mark | Place | What's there |
|---|---|---|
| Way in | (0, 28.4, 68) | The mouth in the bog. The winding way down ends on the overlook; its line is `BeeCavePassage.ROUTE` (world) |
| Overlook | (0, 9.1, 22) | First sight of the hall, the turtle and the Queen. Good for an entrance |
| Long bridge | (1.2, 9.1, 18.2) to (1.2, 7.9, -1.5) | `BridgeToTheQueen`: from the overlook on to the turtle's belly |
| In front of the throne | (-1.2, 8.5, -5.2) | Stand here to talk to her. Room for five on the quilt, all the way to (3, 8, -3) |
| Queen's seat | `QUEEN_CAVE.nest()`, about (-3.1, 9.5, -7.7) | `WaxThrone`, facing south-east (`COURT.FACES`) |
| Behind the throne | (-5.9, 8.1, -8.9) | You can walk round it on the west side |
| Short bridge | (-5.2, 8.1, -10.8) to (-8.6, 8.4, -24.4) | `BridgeToTheOldHive`: from the turtle to the sealed gate |
| Sealed gate | (-13.9, 8.3, -32.7) | `GrandBeeLatisGate`, the grand way into Bee-lantis: see below. Opens only after every ordinary and checkpoint-Bear honey pot has been collected |
| Turtle's nose | (10.2, 2.7, 6.4) | He's smoking `TheBigOne`. Seen best from the south-east |
| West shore | (-24, 0.5, 5) | The checkpoint, with its five pads |
| Rolling floor | (-31.5, 0.6, -3) | `RollingFloor`: where it's rolled; has seats (`sockets`) |
| Curing kiln | (-38.6, 0.6, 9.6) | `CuringKiln` |
| Pantry | shelves at 39 to 40 m, bearing 15 to -18 degrees north of east, on the east ledge (y 8.8) | `WhatTheBearLeft` now, `StoresPutBack` after the bear |
| Hole in the roof | (9, 44, -15) | Daylight comes down here |

The ways that are kept clear, as lines of points: `cave_chamber.spots.get_meta("ways")` with `overlook_west`, `gate_west`, `pantry`, `beach`, `beach_north`, `down`. (The last point of `pantry` is in the rubble; stop one before it.) `tests/queen_cave_qa.gd` walks Stiffles and Larry along all of them.

## What already works

- **Talking to her:** within 4 m of her and up on the turtle (`quests.gd`, `_queen_conversation`). She tells you about the bear, then about the map; after the bear she says her stores are safe. From down by the honey she doesn't hear you.
- **The bear:** the pantry's raided until `story.beaten`, then the shelves fill up again; the gate has a separate all-pot requirement.
- **The gate:** sealed with a big lump of wax until all 85 unique ordinary and checkpoint-Bear honey-pot receipts are collected. Then the seal bursts and the two leaves slide into the rock, if somebody's near enough to see it (40 m); otherwise it's simply open when you get there.
- **Honey:** you can wade in it. It's slow going, and you can always get out again.
- **Weather and light:** no snow, wind or sun in here; the cave's own look comes in as you go down.
- **The narrator** has a beat for finding the place (`bee_cave`).

Side quests written down for later, not built: "Indoor Voices", "Wax Over the Names", "Lights Along the Wall" (docs/town-side-quests.md).

## The gate to Bee-lantis

Built by `scripts/world/royal_gate.gd`, opened by `scripts/bee_latis_gate.gd`. A doorway shaped like one cell of comb in a wall of old stone and sealed comb, four red pillars with gold vines, three gold roofs with a gold skep and crown on top, two stone guard bees with honey dippers, and a fire bowl on either side.

| Node under `GrandBeeLatisGate` | What it is |
|---|---|
| `RoyalGatehouse` | Everything that stays put |
| `SealedComb` (`LeafWest`, `LeafEast`) | The two leaves; each slides 3 m sideways in 4.5 seconds |
| `WaxSeal` | The lump of wax across the middle, with her mark in it |
| `RoyalSeal` | What stops you walking through while it's shut |
| `BeeLantisStoneInscription` | The name over the door. Nothing says how it opens: it's a secret, and it would give the ending away |

## The light

- `scripts/world/queen_yard.gd`: `HUNG` is where a rope comes down from the roof, and what hangs on it; `SLUNG` is the four ropes slung across the hall. The jars swing. Add a row to add a lantern, but keep it dark between them: the pools of light are the look.
- The hall's own dim light is `COURT_FLOOR` in `scripts/subterranean_lighting.gd`.
- The rock is cut into blocks of 24 m, because phones light any one mesh with its nearest eight lamps only.

## The cloth

- **The quilt** (`PatchworkQuilt`) was really dropped on the turtle: `tools/land/cloth.py` works out how it falls, catches on his straps and hangs off his sides. In the game it gives under whoever stands on it and a wave runs through it when somebody lands (`scripts/world/quilt_life.gd`). What you stand on underneath stays still, so nobody trips.
- **The silks** (`LiveSilks`: a throw and two drapes) are simulated while you play (`scripts/props/live_cloth.gd`). To hang one anywhere else:

```gdscript
const LIVE := preload("res://scripts/props/live_cloth.gd")
parent.add_child(LIVE.sheet(func(u, v): return Vector3(u * 1.2, 2.6 - v * 2.4, 0), Vector2(1.2, 2.4), material, {"name": "Curtain", "pinned": func(_u, v): return v < 0.01, "breeze": 0.5}))
```

  Keep them few: three cost about 1.5 ms a frame on one processor core. With nobody within 34 m there's only a still copy.
  Cloth sinks straight through anything that's solid from both sides, as most ground here is. Where it should lie on something, give it that shape again with `LIVE.rests(faces)` and name the bodies it stands in for in `"on"` (see `_silks` in `queen_court.gd`). Whoever walks over a sheet rucks it up under their feet.
- **Fabrics:** `shaders/cloth.gdshaderinc` has twelve (linen, ticking, gingham, spots, waves, coins, blossom, comb with bees, cord, velvet, diamonds, zigzag). `shaders/silk.gdshader` paints one piece of any of them.

## Making it again

| What | How | Takes |
|---|---|---|
| Hall, ledges, ways, lake | `python3 tools/land/sculpt_hive.py hive.bin`, then `godot --headless --path . --script res://tools/land/sculpt_hive.gd -- hive.bin` | about a minute |
| Turtle, quilt, throne, cushion | `python3 tools/land/sculpt_court.py court.bin`, then `... --script res://tools/land/sculpt_court.gd -- court.bin` | about a minute |

Run them in that order: the second needs `turtle_solid.res` from the first. Furniture and people's things are ordinary code: `scripts/world/queen_court.gd` (up on the turtle), `queen_yard.gd` (on the shores and ledges), `queen_air.gd` (smoke, bees, light, the pantry), `queen_cave.gd` (puts it together).
