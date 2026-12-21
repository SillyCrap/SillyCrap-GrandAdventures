# Watch Terrace material pass

The existing scalloped deck now has a texture chart for every plank. Grain
and normal detail run from the cliff shoulder out toward the railing, not
along a world-space texture grid. Board-to-board color, end wear, and the
darker repaired boards retain the assembled look. The approach and stone
supports use the existing scanned footing texture and normal. Timber bracing
uses deeper grain and photographed powder, without shifting the rail shapes.

No changes to meshes' positions, geometry, collision, wind, or the ferry.
The same wood and stone assets are reused; no new texture import or draw
batch was added.

- `tests/watch_terrace_finish_views.gd` renders the actual terrace builder in
  a cropped Godot Compatibility scene, with identical color, camera, lighting
  and geometry for a normal-depth-off/on pair. The wind marker is disabled
  while capturing the pair so blown powder doesn't pollute the comparison.
- `tests/watch_terrace_finish_qa.gd` checks the maps, original floor support
  and exact floor face count, and plays both local characters along the deck.
