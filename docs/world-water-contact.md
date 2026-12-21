# Open water contact and Glacier shallows

The Glacier River, the two Glacier basins and their traversable inlet/outlet
shelves, Jade Market, the ridge meltwater gully, four East Terraces
catchpools and five spillways, Carl's exposed garden race, the riverhead basin and spillway, and the
High Mountain lake, west feeder cascade, plunge pool and two snow-swamp puddles
are registered from 24 actual water meshes. A spatial grid only considers nearby
triangles and tests the same shoreline and crop masks as their materials.
Steep falling sheets still use continuous waterfall foam, not a landing
surface. Ground-height rays keep splash origins off bridges and dry ledges.
The contact system makes no solid shapes or gameplay movement changes.

One shared eight-effect pool reuses short sprays and ripples for planted
steps and on-entry impacts from heroes and boulder, pot, and ice debris.
It does not change drag, buoyancy, water level, or flooding. The test-race
solver remains local to the existing Glacier gate. Frozen ice, lava,
and honey are excluded; rain, terrain snow, and saves still work separately.

Glacier standing water has less opaque shallow edges and soft animated
caustic detail. The existing Graphics refraction option applies only where
the water is still; the off shader does not read the screen. The Glacier terrain,
lake levels, waterfalls, and gate layout were not moved.

## Verification

`tests/world_water_contact_qa.gd` loads Main and exercises the real
controlled Stiffles and Larry in the four terrace pools, Jade Market,
the Glacier catchpool, and the main river. It also checks a real wet walk,
a dry landing, bridge rejection, a rigid drop, excessive displacement,
24 registrations, the live spring-to-river join, and the Glacier refraction toggle. Run with
`godot --headless --rendering-method gl_compatibility --path . -s tests/world_water_contact_qa.gd`.
The Glacier finish and a rigid drop into an East Terraces catchpool were
also rendered in cropped Godot Compatibility scenes. This is not a
device performance test or a five-player/network replay.
