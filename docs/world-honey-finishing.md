# Liquid honey across Grand Adventures

The Bee-lantis falls set the reference: dark amber where syrup bunches
up, lighter gold at thin edges, a glossy shoulder, and broken crescents
at a landing. Outside Bee-lantis the existing honey routes and floor
profiles use the same optical-depth rules through
[world_honey_optics.gdshaderinc](../shaders/world_honey_optics.gdshaderinc).

| Place | Finish |
| --- | --- |
| Honey Bog and Bee Cave mouth | Dark, calm basins with lighter shallow rims, sediment-stained feeder films, and a terrain-fitted connecting outflow whose edges let the bank through. Wax remains distinct from liquid. |
| Bee Cave chamber | The lake, side pools, ledges, hanging droplets and curtains retain their own flow and wake shapes. The plunge bowls get interrupted amber highlights, and the under-bed shows through at shallow edges. |
| Jadeite Mine and Honeyvein | The vats, pools and ore runs use copper-colored body and bright, thin streaks without adding a traversable fluid surface. |
| The Spires | Both actual terrain-fitted honeyfalls use a slower flowing highlight and thinner edges. Their separate curtains, supports and rope/flight clearances are unchanged. |
| Alf’s farm | The exposed honey in the harvest vessels uses the same syrup finish. |
| Bee-lantis | Keeps its existing bespoke fitted basins, wide sheets and multilevel drips. |

These are material changes, not a new solver. None of the water
materials, sticky depth, foot contacts, save rules, collision, geometry
footprints, or stream paths were replaced. Shallow surfaces sample their
own viewport’s opaque scene with no distortion; the already blended
cave-to-bog ribbon uses actual edge transparency. Honey particles and
landing rings keep their original timing; water effects keep their
existing branch.

Godot Compatibility fixtures: `tests/world_honey_qa.gd` checks live
surface assignment headlessly and renders individual cave, mine, and
bog examples in native mode. `tests/spires_honey_runoff_qa.gd` checks
both live routes and their clearances. The standalone Honey Sluice
simulation is still separate. Physical device performance is untested.
