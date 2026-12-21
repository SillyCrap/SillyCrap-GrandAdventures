# Floating sky lanterns: near-ground spill

The low flyers at the Lantern Town, Lantern Pass and Jade Valley launch
packs can now light nearby snow, stone or roofs. Two real lights at most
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
  wick following, height fade, camera distance, dusk response, reset,
  and the two-light cap.
- `tests/floating_lantern_light_views.gd -- /absolute/output`: fixed
  Compatibility capture of the real lantern and real snow material,
  with lighting off/on and with the lantern shifted in flight.
