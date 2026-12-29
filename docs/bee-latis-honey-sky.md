# Bee-lantis: a city-only honey sky and the mountain at its entrance

**Dec 23, new sky** (owner: "You can change the cloud atmosphere we had. It wasnt that good. Do what looks best", "We can do fun clouds", "Keep it a
grand city"). After the concept picture (`assets/concept_atlas/grand_bee_latis.jpg`): teal up high, honey low down, a low sun on the left with long rays,
stars at night. It's four things that share one air (`shaders/bee_sky.gdshaderinc`: `bee_air`, `bee_haze`, and `paint()`, which undoes the film curve so a
colour comes out as written on PC and phone):

- the sky (`shaders/bee_latis_cloud_wrap.gdshader`), still a **sky effect, not a physical dome**, at background depth;
- honey haze standing round the city (`shaders/bee_veil.gdshader`), which softens the mountain behind;
- a light of the city's own from the front left (`bee_latis_arrival.gd`, `_own_light()`), on the city and nothing else, only while somebody's there;
- **the clouds, which are real** (`scripts/world/fun_clouds.gd`, shapes from `tools/land/sculpt_cloud.py`): the sea, towers round the edge that hide the
  cliffs, clouds that look like Stiffles, Larry, a frog and a dolphin, and a way of springy ones from the west balcony up to a big soft one.
  Jump on, hold jump to go higher, every next cloud plays the next note, and the last has honey in it. Fall off anything in the city and a cloud comes,
  catches you and takes you back to where you last stood: a ride, not a jump cut.

## The bowl of mountains

(Owner, Dec 23: "You can make the city sit inside a bowl of mountains with honey waterfalls along the side".) The city stands in a ring of old jagged peaks that's
part of the high mountain and always there. `tools/land/sculpt_bowl.py` sculpts it: tables at the top say how far out the cliffs are, how high the ring is all the way
round (low in the north-east, where the dolphins come in, and a gap in the west, where the sun is), and where the springs are. In its back wall sits the first queen,
60 m of her, with a gold crown and a jar that's always running over.

    godot --headless --path . --script res://tools/land/sculpt_bowl.gd -- DIR mount      # the mountain it stands on
    python3 tools/land/sculpt_bowl.py DIR                                                # half a minute ("ring", "queen" or "look" after it for a part)
    godot --headless --path . --script res://tools/land/sculpt_bowl.gd -- DIR            # assets/models/bee_bowl/*.res

`scripts/world/bee_bowl.gd` puts it up: `rock()` with the mountain, `inside()` and `honey()` with the city, `trees()` into what's strewn on the mountain. The honey
(`flow()`, `shaders/honey_fall.gdshader`) can run along any line of points, so use it for new falls too. It's slow where it's flat and quicker where it's steep.

## Visibility rule

It's a holy place: **nobody sees any of it from outside** (owner, Dec 23), except for one golden tip, "it just piques curiosity". Being near isn't enough. A seat has to
have walked in by the gate (`bee_latis_view_access.gd`, `came_in()`), and three render layers of that seat's camera follow from it:

| Layer | Who sees it | What's on it |
|---|---|---|
| 20 `MASK` | whoever came in | the city, its clouds, honey, sky and haze. Not drawn at all while nobody's in |
| 10 `CLIFFS` | whoever came in | the cliffs as they are inside: warm, no snow, with their own light, and the first queen |
| 16 `OUTSIDE` | everybody else | the same cliffs cold and snowy, the bank of cloud lying in the bowl, the golden tip (`scripts/world/hollow_cloud.gd`) |

Each local seat's camera enables the private scenery layer only if its own player's body is in the city, on the way over the clouds, or on the top of the
keepers' stair, up to 46 m back in the mountain (`bee_latis_view_access.gd`). So the way out glows from far down the stair and the sky never changes in front
of anybody. Peeking in with a third-person camera from elsewhere can't enable it. The shader checks each camera against the city's position as a second guard
(`shaders/bee_latis_dome_gate.gdshaderinc`; keep the two alike). From beside it, above it, or anywhere else on the mountain there's nothing to see of it. No
global show/hide, no world Environment swap, no early unlock.

Keep the gameplay geometry in front of the backdrop. Any new walkable
island outside these zones should extend the gate deliberately and include
a fresh exterior-camera regression check rather than widening it globally.

## Checks

- `tests/bee_bowl_qa.gd`: a goat and a llama tumble in off the mountain, see nothing of the city, and are carried back to where they stood; every spring runs down
  into the clouds.
- `tests/fun_clouds_qa.gd`: a goat and a llama go up all the clouds, a note higher each, find the honey, stand on it and not in it, fall off, and get fetched
  without a jump.
- `tests/bee_latis_honeycliff_qa.gd`: live campaign unlock/threshold with
  two players entering/leaving independently; no physical dome; who's in sees the cliffs, the queen and the honey, who isn't sees
  the peaks, the cloud and the golden tip. In native mode compare simultaneous city,
  tunnel, two side angles, overhead, and a player whose camera only peeks
  past the entrance, and capture both directions.
- `tests/bee_latis_cloud_wrap_qa.gd`: native cloud-only split-view comparison,
  including the foreground depth probe. This test is graphical, not headless.
