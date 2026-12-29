# Outdoor daylight: a directional key and a quiet sky fill

The sky backdrop and its reflections are unchanged. Previously the
ambient source used the sky at full contribution. That left the authored
sun, snow grain, and small shadows competing with the same bright fill.

The day cycle now owns a balanced outdoor fill: one part of the existing
sky plus a quieter, cooler ambient color. Clear weather gets the weakest
fill so the sun can shape banks and buildings; snow, diamond dust, and
blizzards keep a soft minimum. Dusk softens the fill and shifts it cooler
while the direct sun stays warm. Whiteouts lose some of their directional
glare. Exposure, reflection settings, weather triggers, and camera quality
tiers are not changed. No lamps, render passes, shader features or
colliders are added.

- `tests/daylight_grade_qa.gd`: builds the actual world environment,
  checks all four weather modes, dusk, and fallback behavior without the day cycle.
- `tests/daylight_grade_views.gd -- /absolute/output`: matched clear
  daylight, then whiteout and dusk. It shows the Ice Canyon's bell foundry
  on its own ground, without the rest of the world. No physical-device test.
