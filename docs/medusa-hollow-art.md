# Medusa's Hollow, behind the running fall

Stop 6's secret on the [world route](WORLD_ROUTE.md). The owner asked for "her own area on the side of the mountain. A place that you wonder into by accident", so there's no sign, no lamp and nothing on the map until somebody's been.
Until December 30 she lived in a nook off the West Pass; that house is still there, boarded up.

## Why there's a cave

Before the river found its way over the shelf it came out through the rock below it: a long low hall, washed smooth, with its mouth behind the water that goes over the edge now. A spring still comes in at the back, fills a pool and runs out at the mouth.
It never freezes in there and no snow gets in.

## The way

From the road's bend just after the covered bridge (82.8, -259) a ledge goes along the wall of the gorge, with a stone lip on the side where you'd fall, in behind the running fall at (53, -286). Height 27 down to 23.6. Everybody fits, and everybody can walk it both ways.
Over the little bridge is her yard; the other way is the fire.

## What's there

- **Her house** (SHOES OFF. EYES DOWN.) and **her counter** (WEATHER. 3 GOLD. NO EXCHANGES.). Buying the weather and waking a tarot card work as before: `npc.gd`, [`medusa-activation-framework.md`](medusa-activation-framework.md). There's only one Medusa, and the shrine behind Cloud Dock isn't hers.
- **The queue.** Two who looked at her while they were waiting, and **the third in line**, who's still flesh and has seen you push in. Somebody buys the weather: he has something to say about that too.
- **The testers** (DO NOT TEST): rain, snow, sun, storm, and wind, which is labelled empty. Butt a jar and what's in it follows whoever did it about for a quarter of a minute. Storm bites once. There's always another jar.
- **The stone cat** (DO NOT KNOCK, YOU WERE TOLD). Was holding it in when she looked. Knock three times.
- A mirror salesman who's stock now, a line of washing for twenty-three snakes, the offerings and NO REFUNDS ON STONING, the pot, and a crate marked SOCKS, RETURN TO BEAR, with a light in it that ought not to be there. Nobody explains that one.
- **The fire**, with room for five (`MedusaHollowFire`). Old saves from the nook wake up at the West Pass's fire.
- **The old house** on the West Pass: MOVED. TOO MANY VISITORS. NOT TELLING YOU WHERE. (IT'S DAMP AND IT'S LOUD.)

## Files

- The ground: `falls_land.gd` (`HUSH` the ledge, `HOLLOW` the floor, `POND`, `RILL`, `SPRING`). The rock over it: `sculpt_two_falls.py hollow` ([two-falls-camp.md](two-falls-camp.md)).
- `scripts/medusa_hollow.gd` puts it together, `scripts/world/medusa_things.gd` has the drawings (building kit), `scripts/world/old_hollow.gd` the old house.
- `scripts/props/weather_jar.gd`, `own_weather.gd` (give anybody their own weather: `load(...).give(pet, "RAIN", from)`), `stone_secret.gd`. The third in line: `falls_folk.gd`, `Queuer`.

## The stone people

Real animals from the game, not made-up shapes: a cat in the middle of a swat, a ram who was telling somebody something, a rat, a badger, and the cat who mustn't be knocked on.
`petrified_guest.gd` takes one frame of their own animation, bakes it into a still mesh with its own far-off versions (no skeleton, no player left), and `shaders/petrified.gdshader` makes it stone, with moss where it's damp. Each stands on a foot that goes down as far as the floor does (`_footing`).
Any new one: `MedusaHollow.stone_guest(parent, where, size, turn, "ram", "fidget", 0.65)`.

Tests: `tests/two_falls_qa.gd -- part=medusa`; `tests/medusa_hollow_main_qa.gd` (both heroes from the road to her counter and back; `-- --petrified` for the statues, `-- --tarot` for the card); `tests/petrified_guest_qa.gd`; `tests/tarot_medusa_activation_qa.gd`.
Pictures of the cave by itself: `godot --script tests/medusa_hollow_native_views.gd -- <folder>`. Not looked at on a real phone or a Steam Deck yet.

Phone cost (light version, with shadows): 455k triangles from the bridge, 605k from the fire to the house; it was 850k, because the whole mountain was drawn behind the rock. `scripts/world/behind_rock.gd` leaves out what the rock hides while everybody on that screen is inside, and puts it back when anybody comes out. From the road by the covered bridge, looking along the ledge: 885k, still too much (aim 600k).
