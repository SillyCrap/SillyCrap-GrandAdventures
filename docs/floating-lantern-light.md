# Floating sky lanterns: near-ground spill

The low flyers at the Lantern Town, Lantern Pass and Jade Valley launch
packs add a faint amber spot to snow, stone or roofs right under the wick.
The per-light radius is capped at 3.6 m and dusk energy at 0.50; spill
falls off above roughly 2 m and disappears by 3.45 m of clearance.
Two real lights at most
per Town or Pass launch pack, one in Jade Valley. The light follows the
wick. It fades as ground clearance grows, strengthens at the low sun,
and cuts out of the distance budget well before the lantern's paper shell
disappears. Ascents, wind, wraps, colors and visible lantern counts are
unchanged. The far skyline and the decorative high hover groups still
use their original emissive-only art.

The pool checks nearby solid surfaces on a short cadence, only around
local players; it uses no shadow maps. Player geography may activate
more than one pack in separate split-screen views.

- `tests/floating_lantern_light_qa.gd`: actual Godot ground query,
  wick following, capped radius and energy, height fade, distance, reset,
  and the two-light cap.
- `tests/floating_lantern_light_views.gd -- /absolute/output`: fixed
  Compatibility capture of the real lantern and real snow material,
  with lighting off/on, shifted in flight, and after climbing out of range.
