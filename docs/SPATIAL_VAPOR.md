# Spatial vapor

The shared shader `shaders/spatial_vapor.gdshader` samples an animated density
field inside a box. The box itself is never drawn. The smoke has real depth
from different camera angles and fades at opaque geometry using the current
viewport's depth buffer. The same material works with a stationary vertical
plume or the moving trail behind the Queen's jar. It does not use screen-color
copies, flipbooks, facing cards, or Godot's Forward+ volumetric fog.

- `Smoke.build(position, kind)`: use `"chimney"`, `"incense"`, `"campfire"`,
  `"summit_campfire"`, or `"kiln"`. Keep the base at the point where smoke
  actually emerges. Each active source uses one bounded draw; the local
  wind is sampled at eight updates per second.
- For the mouth exhale, add an `"exhale"` source as a top-level child, place
  it at the mouth and rotate its UP axis toward the breath direction. It
  drifts after emission and frees itself.
- The Queen samples the jar lip and retains world-space advected points.
  One volume connects the points instead of drawing separate puffs. A large
  relocation breaks the trail, and normal NPC proximity rules suspend it.
- Campfire sparks, flying ash flakes, and the distant volcano cloud are
  separate effects; this shader is not a replacement for them.
- Give a plume a close range and its own size and opacity. Pixel cost grows
  with its visible screen area and overlapping boxes. Keep device and
  split-screen performance verification separate from native visual QA.

Use a **rendered** Compatibility session (not headless) to check the shader:

```sh
godot --rendering-method gl_compatibility --script tests/spatial_vapor_qa.gd
```

This checks both perspective and orthographic cameras, opaque depth occlusion,
and the actual incense/fire factories. Set `SPATIAL_VAPOR_PROOF` to an existing
output folder for orbit frames. `tests/queen_honey_motion_qa.gd` separately
checks the moving jar, culling, and the unrelated cloth/leg motion.
The renderer-specific depth conversion follows
[Godot's depth reconstruction documentation](https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html#depth-texture).
