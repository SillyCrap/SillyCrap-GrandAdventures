# Mount Gloom Wharf: ore trestle finish

The existing deck and ramps use board-local grain and normal coordinates.
The dark repaired planks remain distinct, and tilting a ramp doesn't
twist its grain toward the world axes. The flat-colored footings, hoist
fittings and rope now use existing stone scans, cast-iron pitting and
fiber maps. They retain a dark, soot-worn palette, separate from the
passenger shelter's roof and the molten gorge. No new texture imports.

A native comparison against the previous script matched the ferry stop,
all 63 collision shapes, and all ten deck/gangway batches' vertex and
index buffers exactly. Changes are limited to vertex UV/tangent data and
surface materials. Ferry routing, lava and the hoist's movement are unchanged.

- `tests/gloom_wharf_finish_views.gd -- /absolute/output`: cropped Godot
  Compatibility view of the real wharf builder, plus normal-depth off/on
  with matched lighting.
- `tests/gloom_wharf_finish_qa.gd`: live material bindings and two local
  characters crossing the central ore deck. Excludes the south transition:
  a straight return toward the first ramp contacts existing trestle shapes.
  This pass does not change that geometry or claim a new ferry boarding
  or physical handset timing test.
