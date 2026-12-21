# Bee-latis: a city-only honey sky and the mountain at its entrance

This is a **sky effect, not a physical dome**. Bee-latis keeps its original
balconies, railings, chimes, and roof canopies. A yellow-white sky sits behind gold cloud layers with dense amber folds
and bright honey edges. The lower cloud sea uses the same warm shading;
the layer still covers the lower world. The sky wrap stays at background
depth. These layers do not alter
the game's general atmosphere, save state, controls, or physics.

Turn around after walking out from Bee Cave. Its actual entrance stays
connected to the mountain: textured and shaped 3D buttresses extend the
near cave rim. Beyond them sits the larger photographic crown. The two
use matching shade, warm orange sandstone, and projection near the seam. The 4K layer
is a crop from Gregg Montesi's CC0 [Lady Mountain photo](https://commons.wikimedia.org/wiki/File:Lady_Mountain,_Zion_Park.jpg).
It has no sky baked in, terrain collider, or visible rectangle behind it.

## Visibility rule

Each local seat's camera enables the private scenery layer only if its
player body crosses the city threshold. Peeking in with a third-person
camera cannot enable it. The shader independently checks each camera
against the live city's position and bearing as a second guard. The effect
starts after crossing the city side of the entrance, and
follows the main arrival span and the transverse chime square. Close
lateral air outside those routes, the cave tunnel, and exterior overhead
views are excluded. There is no global show/hide or world Environment
swap. A player inside can see the reveal while another local seat in
the tunnel continues to see the regular cave. No early campaign unlock.

Keep the gameplay geometry in front of the backdrop. Any new walkable
island outside these zones should extend the gate deliberately and include
a fresh exterior-camera regression check rather than widening it globally.

## Checks

- `tests/bee_latis_honeycliff_qa.gd`: live campaign unlock/threshold with
  two players entering/leaving independently; no physical dome, no extra collision, mipped photographic
  crown, true 3D lower rock. In native mode compare simultaneous city,
  tunnel, two side angles, overhead, and a player whose camera only peeks
  past the entrance, and capture both directions.
- `tests/bee_latis_cloud_wrap_qa.gd`: native cloud-only split-view comparison,
  including the foreground depth probe. This test is graphical, not headless.
