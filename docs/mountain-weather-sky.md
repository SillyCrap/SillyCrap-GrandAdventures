# Mountain sky and distant views

The main outdoor environment draws the sky at the active viewport's resolution.
It is not a baked cloud image. The new field gives white cloud tops blue-gray
undersides in daylight, with red rims and near-black bases when the sun is low.
The sun now reaches 0.45° above the horizon (previously 3°); it still climbs
back up in the next-day sequence. The daylight key is more neutral for white
snow, and window and lantern dusk lighting continue to use the same sun cycle.

The horizon beyond playable terrain layers softened photo ranges, a distant
ridgeline, and a low cloud deck. The sky has no floor, collision, waypoint, or
streaming callback. It does not put replacement scenery in front of local
geometry or change the individual Cloud Dock or Bear Summit cloud layers.
Mount Deborah and Far Titlis are reused from the existing, credited 1536×1024
assets; no textures are upscaled. Cloud and horizon haze detail is generated
at the display resolution. The full cloud field is not baked into reflections;
those use a simpler sky gradient.

The same upper cloud density is sampled toward the sun from the exterior land
material. This makes soft cloud-shaped shadows that move over terrain without
new geometry, lamps, shadow passes, or any change to indoor lighting. Building
materials keep their ordinary direct shadows and window light.

Validation:
- `godot --headless --path . --rendering-method gl_compatibility -s tests/mountain_horizon_qa.gd` verifies real two-seat startup, that both views use the live sky, aligned sun and sky, low-sun window output, and blizzard coverage.
- `tests/mountain_horizon_views.gd` generates matched views from cropped production location builders (not full-map gameplay captures). Pass an output directory after `--`. Actual phone and Steam Deck frame pacing remain unverified.
