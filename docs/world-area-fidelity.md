# World area fidelity checks

The target is **10/10 against this game's concept art**, not photorealism.
Use the real-life references to inform how things fit together, and the game
art to decide which parts to exaggerate. Don't award points for adding
detail that does not change the read from a normal gameplay camera.

| Check | Points |
| --- | ---: |
| Recognizable silhouette and focal landmark, including from the approach | 3 |
| Logical terrain, local routes, entrances and connections | 3 |
| Place-specific materials, construction and atmosphere | 2 |
| Tells players what people or creatures do there | 1 |
| Reference-matched in-engine camera and verified local gameplay | 1 |

Review each area on its own. Keep the same camera when comparing a fix at
one point, and check a traveling camera before accepting a whole district.
Test collision, paths, pop-in and feature readability without removing fog
or snow. Desktop software-rendered captures do not certify Android FPS.

## Jade Valley terraces

The roofline is intentionally staggered, but this pass targets the narrow
lanes and places to stop. The lower and middle shop foundations follow
individually offset seats and angles; their old frontage rhythm is no
longer one row duplicated on every shelf. The tea landing tapers off the
stair corner into a stone court with feathered edges and a short downhill
drain. The main ramp and upper promenade stay the through routes. Separately,
the guildhouse construction checklist lives in
[Jade Valley Architecture](jade-valley.md) (rebuilt on Dec 23; that page is about the new town).

## Current review

Scores are directional art reviews, not a promise that the whole map was
verified. A local Godot test is distinct from a phone or online test.

| Area | Current review | Largest gap to close |
| --- | --- | --- |
| Jade Valley terraces | 7.5/10 | Build a stronger alley-to-courtyard sequence and better connect the steps to the rock. |
| Bear landmark and switchback | 7.8/10 | Join the cheek and forehead masses into the glacial shoulder. |
| Bear's playable summit and gym | 8.3/10, reviewed separately | Stage belts and training gear as purposeful objects and give the ringside apron more shape. |
| Lantern Pass | 7.8/10 | Give the inn an active caravan routine and a usable interior. |
| Frostbite Monastery | 7.7/10 | Give the pilgrim stair a real inner hall and establish a stronger ridge silhouette. |
| Cloud Dock | About 7/10 | Break the long quay into layered landings and test more working crane activity. |
| Alf's plateau farm | About 8/10 | Improve the outside skyline and add more evidence of daily life around the homestead. |
| Honey Bog and Bee Cave | About 8/10 | Check the stone arch from the moving camera and add more depth to the interior shelves. |
| Mount Gloom outer crater | 7.4/10 | Expand the silhouette of the ash column and tie its foot into the surrounding ridge. |
| Jadeite Exchange workface | About 7.2/10, up from 6.5 | Check the new honey and lantern lighting from the upper galleries. Other mine rooms still need review. |

Other major locations, including Wind-Bell Fortress, Medusa's retreat/shrine,
the main hub and their connecting routes, should be reviewed and graded
from the current draft before claiming map-wide coverage.

## Honey Bog and Jadeite route

- [x] Compare the boardwalk approach with `1797474320644.jpg`. Drooping
  willows frame the pavilion, rope rails follow the planks and pads drift
  over rippled honey. The Bee Cave stone follows the playable tunnel rim.
- [x] Compare the Exchange with `1797488679737.jpg` and `1797488179027.jpg`.
  Separate the green ore from the amber runoff and light the Line 3 stop.
- [x] Walk Stiffles and Larry from the shaft to Mount Gloom without jumping.
  Follow the amber arrows past the cart and take the gold arch on the left.
  Check each player's prompts and camera reset with
  `godot --headless --fixed-fps 60 --script tests/jade_route_qa.gd`.
- [ ] Walk the boardwalk and upper galleries with a moving camera. Check
  foliage transitions, fog, route signs and the lanterns in split screen.
- [ ] On Android, record cold load time, peak memory and frame times entering
  and leaving the bog. Repeat after a second visit on the same device.

### Boardwalk rendering check

After import, run from the project root with a display attached. Append
`-- /path/to/bog.png` to capture the view.

```sh
godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 800x450 --script tools/qa/honey_bog_view.gd
```

Godot 4.8, Mesa llvmpipe, mobile budget enabled, 1276 × 716 player
viewport. The two local runs used the same available assets and camera
with fog and the character visible. Draws and primitives include shadows.
Memory is the renderer's estimate for the whole scene.

| Boardwalk view | Before (`e399fe2`) | After |
| --- | ---: | ---: |
| Draw calls | 3,639 | 2,864 |
| Primitives | 2,602,277 | 2,542,366 |
| Renderer memory | 721 MiB | 562 MiB |

## After the 10/10 map pass

- [ ] **Police officer's snow cone.** Animate the cop taking out a cone,
  scooping snow directly from the ground, and eating it like ice cream.
  Do not start the animation until the map fidelity pass is complete.
