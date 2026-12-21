# Lantern Town: texture coverage, pass one

The texture sweep follows the spawn plaza and lower market lane. Shop infill
uses the existing Cloud Dock mineral grain and grain-preserving timber, with
dressed stone beneath the buildings. Painted roof tiles keep their eave-oriented
pattern and gain surface wear from the same bank. Wool replaces the placeholder
weave on market curtains. The lower street's lanterns and lookout rail retain
their painted colors with fine surface grain.

The swept path still shows the original flagstones and snow masks; the town
section only adds a little Stony Dirt Path grain to the exposed treads. This
pass does not change meshes, layouts, route widths, collision or snow stamps.
The scenic skyline and other regions continue to use their own materials.

- Source details: [Cloud Dock stone](../assets/textures/cloud_dock_stone/SOURCES.md)
  and [world detail kit](../assets/shared/world_detail/README.md).
- Test: `godot --headless --script res://tests/lantern_texture_sweep_qa.gd`.
- Matched cameras: `godot --rendering-method gl_compatibility --script res://tests/lantern_texture_sweep_views.gd -- /absolute/output/dir`.
  This fixture runs the live plaza and lower-street builders under a fixed
  camera and omits play actors and the extended terrain for a clear A/B.
