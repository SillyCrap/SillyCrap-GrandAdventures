# The mountain: world plan

**Where everything goes from here on: [WORLD_ROUTE.md](WORLD_ROUTE.md) (Dec 22).** This page is the older plan, kept for its notes.

The journey wraps round one great mountain, from the bottom to the top, with lots to explore on the way.
It is built from the concept images and models in Drive.

## The big idea: Mountain Mayhem

Everything is on one giant mountain chain. You travel up and down it, from the bottom (the valley town, the
bee cave at the base) to the top (the bear's boxing ring), crossing bridges from one peak to the next. No
flat open world: always climbing, dropping, and crossing.
- Each peak is a stop: a village, a shrine, a market, a fort.
- Peaks are linked by bridges (stone arches, wooden plank bridges, long sagging rope bridges) over gorges,
  rivers and waterfalls.
- Paths switchback up the faces: stairs, terraces, ledges, scaffolds bolted to the rock.
- What's built so far, read this way: the town at the bottom; the river and its bridges; the five-tier
  terraced climb on the east bank (the first ascent, toward Medusa's shrine on its spur); the climb's
  canyon and chasm up to the summit.

## The route

1. **The base: snowy side.** The town (today's town), in heavy snow and blizzards. This is where the story
   starts.
2. **Round the mountain.** Towns and villages along a path that wraps round the slopes. The snow gets
   lighter as you go round.
3. **The far side: clear and sunny.** Little snow, warm light, gardens. A different mood, with different
   townsfolk and shops.
4. **Up and round to the summit: the bear's cave.** A bear's-head crag with a boxing ring on top, in front
   of the cave mouth, full of treasure. The final fight is here, for the last of the honey.
5. **Back down to the base: the bee cave.** It's hidden deep at the foot of the mountain, behind a city and
   a forest. Inside, honey runs down the walls into a honey lake, and the Queen Bee nests on top of the
   giant upside-down turtle (the "Topsy Turvy Traveler" model). Bring her the final honey and she's happy:
   the ending.

## Weather by side

- The snowy side is blizzards and deep snow; the sunny side is clear with little snow.
- The weather blends as you go round. The current weather system (and Medusa's sales) work on top of it.
- **Done:** the town side snows; round to the east (terraces, shrine, Cloud Dock) the ordinary snow clears to
  warm sunshine and blue sky, and Jade Valley is mild. The summit stays wild. Anything Medusa sells blows
  full strength anywhere. Still to come with the sunny-side models: greener ground, blossom and bamboo.

## The grand climb (25-30 minutes to the Bear's Peak)

The old summit is now **Summit Camp**, the base camp. The real mountain (scripts/high_mountain.gd) climbs on behind
it: about 1.5 km of carved trail in long switchbacks, from 13 m up to 192 m, to the Bear's Peak above the clouds.
The bear's-head crag stands right behind the peak, visible from town all game.

| Stop | Where | Status |
|---|---|---|
| Summit Camp | the old summit | trail out the back is open; camp dressing to do |
| Lantern Pass | a village on a flat pass (pad) | built: houses (red, green, gold, grey roofs), the Warm Mug Inn, stalls, gates, lanterns strung over the street, ~90 floating sky lanterns, prayer flags, six folk |
| The Spires | three rock spires, two rope bridges | built: bridges, gorges, a lookout on the middle spire (pavilion, telescope on the Bear's Peak, benches), flags spire to spire |
| Frostbite Monastery | a cliff monastery in blizzard country | built: gold-roofed hall, pagoda, monks' cells, flagstone yard, the great bell (B rings it), prayer wheels that spin as you pass, incense, spindrift, five monks |
| The Bear's Peak | the top | flag and bear moved up; ring, cave, treasure to move; bear-head crag to sculpt |

Still to do for the time target: a town or distraction at each stop (shops, side quests, secrets), the ferry as a
mid-way shortcut (Cloud Dock -> Lantern Pass), shortcuts down unlocked once you've climbed, narrator beats for
each stop, and the bear-head crag: built (scripts/bear_crag.gd: ears, brow, muzzle and nose, glinting eyes, an open mouth with icicle fangs).

**Jade Valley** (the city at the foot of the west pass): the walled city, and now climbing the hill behind it in three
walled terraces of houses (scripts/city_tiers.gd), stairs and gates up the middle, a seven-tier pagoda on top. Still to
come: canals, crowds, market streets.

## Places and set pieces

- **Medusa's hut & shrine:** done. Hidden up in the hills above the east side of town. It still needs a
  proper path up to it, and some secret approach.
- **Stiffles goat-guru statue:** done, on the terrace. More statues could go round the mountain.
- **The bee cave and the turtle:** done (Jade Valley, the cave, the honey lake and falls, the turtle and
  the Queen Bee). Better cave models would come from the asset list.
- **Bear's cave boxing ring:** a rebuild of today's summit arena.
- **Drive asset packs** (Snowbound Village Terrain Set, Winter Stone Path Tileset, Snowbound Pagoda Builder
  Set, Seasonal Garden Sprites): kit pieces for building the towns round the mountain.

## Narrator as guide

- Hints when the player wanders off or stalls ("The honey, Stiffles. The HONEY."), getting more impatient
  each time.
- Hints for the next goal: the map pieces, the cave, the bee.
- **Done:** after a while with nothing new (sooner when far off) the narrator points at the nearest map
  piece or the bear; then a nudge, a sigh, a sulk, and the hint again. Arrival lines for the new areas.

## Assets in use (from the Drive packs)

`tools/blender/split_kit.py` cuts each kit sheet into pieces, in `assets/models/kit/`:
- bridges: `bridge_stone` (arched), `bridge_wood`;
- stairs: `stairs_stone`, `stairs_stone2`;
- rocks: `rocks_a`–`d`, `boulders`;
- plants and fences: `fence`, `pine_clump`, `bush_snow`;
- walls and gates: `wall_red`, `wall_red_window`, `wall_moon`, `gate_red`, `platform_wood`, `wall_stone`, `base_stone`.

More are in the packs (path tiles, cobble squares, roof pieces, beams, railings) and can be cut out as needed.
The garden-sprites pack turned out too small and wispy to use at this scale.

## Assets still needed (to match the concepts)

Single models are best (or kit sheets laid out with gaps between pieces, like the last ones).

### Town and market
1. A market stall with produce (fruit and veg crates, awning). Two or three variants.
2. Barrels, crates and sacks (a little cluster).
3. A hand cart / wagon.
4. A string of red lanterns, and a lantern post.
5. A water wheel (from the cliff-town concept).
6. A well.
6b. A small arched footbridge for the river (Chinese moon-bridge style, timber or stone, about 10 m long, low over the water). The kit bridges are too big and chunky for it.

### Cliffs and gorges
7. A rope-and-plank suspension bridge (long, sagging).
8. Wooden scaffold walkway sections, bolted to a cliff.
9. A wooden crane / pulley with a hanging net of cargo (the dolphin dock).
10. A cargo saddle with crates for the dolphins (or a dolphin model with cargo on).
11. A watchtower (wooden, on stilts).
12. A wooden fortress / palisade arena (the clifftop ring in the concept).

### Sunny side
13. A cherry-blossom tree, a green bamboo clump, a flowering bush (for the clear, sunny side).
14. Grass and flower patches (bigger than the garden sprites).

### Bear's summit (boxing ring)
15. A boxing ring: ropes, corner posts and canvas, snow-dusted; a championship belt on a stand.
16. A treasure pile (gold and honey jars) for the cave mouth.

### Bee cave
17. Honey stalactites and dripping honey falls.
18. Glowing mushrooms, a rope bridge inside a cave, and a honeycomb throne / nest for the Queen Bee.

### Signs and character
19. Wooden signposts (arrows) for pointing the way.
20. A campsite: a tent, a bedroll, a cooking pot.

## Checklist (outside the world)

### Feedback round (Dec 17): bugs and asks, in rough order
- [x] Texture glitch at the west-pass camp (the tent renders as flat, inside-out panels)
- [x] Weather by place: no wind or snow inside caves; the wind sways rope bridges as you cross
- [x] Notifications (Alf playing etc.) only for players near enough to see or hear it
- [x] Dolphins fly through buildings: keep them clear
- [x] The turtle: give it life (breathing, legs paddling slowly); a way up onto it to talk to the Queen Bee
- [x] Cave: an easy-to-find exit; going in or out is a walk forward and a fade, not a pop
- [x] Larry fades when he's between the camera and you (solo); keeps a little further off
- [x] Idle too long: your character farts; your partner nearby sniffs it and passes out for a moment
- [x] Pause menu: per player (opens in their own screen, only their controller drives it); several open at once (the world waits for the last)
- [ ] Pause menu: a visual overhaul (with the icons and menus item)
- [x] Camera view choice per player; speech bubbles scale with the view (and with distance)
- [x] Paths easier to see (less snow over them, buildings clear of them): the trails are worn into the land
      (packed snow down to earth and pebbles, ragged edges), cairns with prayer flags at the bends of the long
      climb, a fingerpost by where you start. Medusa's path is only faintly trodden, on purpose
- [x] Medusa: her own place on the side of the mountain you wander into by accident; a better hut, not in the way
      (Medusa's hollow: a nook in the mountainside off the Jade Valley pass, up a faint path between the pines:
      her hut, a bubbling green cauldron, lanterns, stone statues of folk who looked her in the eye. The old
      shrine stays on the way up the ridge to Cloud Dock)
- [x] Ralph (the frog) is hard to spot: bigger, about more
- [x] Characters' powers: Casey drinks and everyone near chills out (cancels power-ups); Cheeks calls his gang to
      swarm everyone nearby; Alf plays music; Ralph flips people off and pulls out his honey weed (everyone near
      moves the opposite way to what they mean to)
- [x] The intro climb: a rock path up the cliff instead of the lift and tower; the ice wall anyone can crack;
      a rope bridge over the chasm, Larry's glide a shortcut to a reward
- [~] The world laid out like docs/refs/world_map.jpg (the "map" image): spawn/hub on the far (left) side, paths opening out
      into the rest; groundwork first, then fill in. Read against the map, today's world already runs the same way
      round: Jade Valley, the bee cave and the bog down to the west (the map's lower left), the bear's peak straight
      ahead (north), the terraces and Cloud Dock to the east (the map's farms and cranes). Done: the volcano, out west.
      Still to do: the big walled city climbing the peak's base (Lantern Pass), rice terraces, a lake and falls east.
- [x] Jade Valley (city and bee cave) much lower down than the spawn (32 m below the plaza now, was 16), and more open
      (a broad pass down, the valley floor widened west)
- [x] A honey bog at the foot of the mountain near the Queen Bee, all frogs (docs/refs/honey_bog.jpg): five honey
      pools (wade in: sticky, slow), boardwalks with rope rails, pavilions, red houses, a pagoda, lily pads, reeds,
      bamboo, stone lanterns; six frogs (Old Croaker, Lily, Hopsworth, Sir Ribbington, Gloop, Bogdan)
- [~] More fun towns, each looking different (done: Lantern Pass, Frostbite Monastery, the Spires lookout, the honey bog gone green; to come: the Spires lookout, Bear's Peak camp, the frog bog village grown out, the jadeite mine)
- [x] **The jadeite mine** (the Jadeite Mineshaft concepts, the Stinky Mine Bee model): past the monastery a rockfall
      blocks the trail; the old mine beside it is the way on. A timbered shaft into a great chamber: glowing jade out
      of every wall, split jade boulders oozing honey, rails and carts heaped with jade, scaffolds and ladders, red
      lanterns strung across, honey vats and MINE HONEY BOOZE. Seven Stinky Mine Bees chip at the jade, mutter, and
      fart (stand close and you'll keel over). Out the far end:
- [x] **Mount Gloom** (a Mount Doom nod): black, scorched, cracked and glowing; lava you'll bounce out of (HOT HOT HOT);
      a smoking volcano behind; a dark tower with the flaming Eye of Honey that turns to watch you; "one does not
      simply walk to the Bear". A sky dolphin waits at the edge to fly you up to the Bear's Peak.
- [x] **Stiffles' secret shrine** ("Our Lady of the Hoof") on a rock pillar in the hills west of town, reached by an
      old rope lift hidden behind the pines; a gold-roofed shrine over her statue, candles, honey offerings, incense,
      prayer flags, six goats kneeling round her. And goats out all over the climb (Stiffles' kin, each a bit different).
- [x] **No jump cuts in or out of places underground**: every way in is a real tunnel that darkens as you go; by the
      far end your screen's black, and that's where you're carried through; you come to in another tunnel's dark end
      and walk out into the light (the bee cave both ways, the mine at both ends).
- [x] **The ground's imperfections**: wind ripples, mottling and grubby patches in the snow, thin spots showing earth
      and dry grass, pebbles and twigs, dimples; lichen and blotches on the rock; scorched ash round Mount Gloom.
- [ ] **AI movement (procedural animation):** a system that moves each character's limbs to fit what's under
      them and what they're doing, instead of only playing canned clips. A first step that works in Godot today:
      foot IK (feet plant on slopes, stairs and the rope bridge's planks; hips drop to match), look-at for heads,
      and physics-driven secondary motion (ears, tails, Larry's luggage). Then, as a research step: a trained
      motion-matching or learned-locomotion controller (a small neural net picks the pose each frame from a
      library of motion), trained offline on our own clips, run in-game. To be tested character by character.

- [~] Odd jobs (scripts/quests.gd): Honey for the monks (Innkeeper Bo -> Abbot Gyal, carried on your back, 6 gold),
      Old Wen's hat (lost at the Spires, 4 gold). More to come.
- **Side quests and silly stories** (to fill the climb's 25-30 minutes): proper little quests with a beginning,
  a middle and a payoff, told in the game's voice (the narrator chiming in). Characters smoking that sweet honey
  (Alf's patch, a honey-smoke den in Lantern Pass, the monks "meditating"). And real ways to **earn gold** that
  aren't beating up the thief cats: odd jobs (deliveries up the mountain, herding the jui jui, helping the
  porters at Cloud Dock), finding lost things, winning small contests (snowball fights, races, a honey-eating
  contest), busking with Alf, selling what you find.

- **Updates for everything, privately: the PC Bridge as the update hub.** The Bridge signs in to GitHub once
  (your login stays on that PC), pulls new builds of the game, SillyPad and the handheld app from the private
  repos, and the phone, the handhelds and the game ask the Bridge over Wi-Fi for anything newer (tap to update).
  Nothing public, nothing on Google Drive. Replaces the on-hold in-game update button.
- **Camera: closer, without the goat in the way** (to play with). First go: the "Adventure" view (default now):
  over the shoulder, a 35 mm-ish lens, them off to the left, looking ahead of where they go; walk by default,
  hold sprint (RT / left stick click / Shift) to run. It feels far away. Ideas to try, as options to
  compare in the pause menu:
  - a narrower lens (62 deg -> ~48-50 deg): everything looks closer without moving the camera at all;
  - frame the goat low and off to one side (rule of thirds) and aim past it, at a point a few metres ahead of
    where it's going, so the view opens up in front instead of being filled with goat;
  - pull in closer when standing still or in towns, ease back out at a run or on big open stretches;
  - fade the goat a little when the camera's right up behind it (or a wall's between).
  Today: Shoulder 1.6 m (offset), Low 4.3 m (default), Normal 5 m, High 6.2 m; 62 deg lens.

- [ ] **In-game update button** (on hold, waiting on the choice of where builds live): when a newer build
  exists, show an Update button. On desktop it downloads the build and swaps it in; on Android it downloads
  the APK and opens the installer. The choices for where builds live:
  1. a separate public releases-only repo that CI publishes to;
  2. making the game repo public;
  3. builds plus a small version file in a Drive folder.
- [ ] Professional app icons and menus.
- [ ] Distant birds should look like Walter.
- [ ] Split Cheeks from his crate.
- [ ] Higgsfield list (docs/higgsfield_todo.md), when there are credits.


## Medusa’s Tarot dimensions (owner decision, Dec 21)
Medusa's Hollow becomes the primary Tarot quest hub, distinct from the Hidden Shrine. Earn a location-specific Tarot key by completing one of her quests; use that card to open an alternate dimension at its matching location, face a superboss, and claim the additional Honey Pots required for completion. Current Tarot artwork is received (25 numbered faces and back; Archive excluded). Exact card and boss mapping remains open; existing weather mechanics are not removed by this design note. See [the dedicated progression notes](medusa-tarot-dimensions.md).
