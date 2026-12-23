# Bee-latis: a city-only honey sky and the mountain at its entrance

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

Turn around after walking out from Bee Cave. Its actual entrance stays
connected to the mountain: textured and shaped 3D buttresses extend the
near cave rim. Beyond them sits the larger photographic crown. The two
use matching shade, warm orange sandstone, and projection near the seam. The 4K layer
is a crop from Gregg Montesi's CC0 [Lady Mountain photo](https://commons.wikimedia.org/wiki/File:Lady_Mountain,_Zion_Park.jpg).
It has no sky baked in, terrain collider, or visible rectangle behind it.

## Visibility rule

Each local seat's camera enables the private scenery layer only if its own player's body is in the city, on the way over the clouds, or on the top of the
keepers' stair, up to 46 m back in the mountain (`bee_latis_view_access.gd`). So the way out glows from far down the stair and the sky never changes in front
of anybody. Peeking in with a third-person camera from elsewhere can't enable it. The shader checks each camera against the city's position as a second guard
(`shaders/bee_latis_dome_gate.gdshaderinc`; keep the two alike). From beside it, above it, or anywhere else on the mountain there's nothing to see of it. No
global show/hide, no world Environment swap, no early unlock.

Keep the gameplay geometry in front of the backdrop. Any new walkable
island outside these zones should extend the gate deliberately and include
a fresh exterior-camera regression check rather than widening it globally.

## Checks

- `tests/fun_clouds_qa.gd`: a goat and a llama go up all the clouds, a note higher each, find the honey, stand on it and not in it, fall off, and get fetched
  without a jump.
- `tests/bee_latis_honeycliff_qa.gd`: live campaign unlock/threshold with
  two players entering/leaving independently; no physical dome, no extra collision, mipped photographic
  crown, true 3D lower rock. In native mode compare simultaneous city,
  tunnel, two side angles, overhead, and a player whose camera only peeks
  past the entrance, and capture both directions.
- `tests/bee_latis_cloud_wrap_qa.gd`: native cloud-only split-view comparison,
  including the foreground depth probe. This test is graphical, not headless.
