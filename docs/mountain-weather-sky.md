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
- `tests/regional_mountain_horizon_views.gd` generates matched views from cropped production location builders (not full-map gameplay captures). Pass an output directory after `--`. Actual phone and Steam Deck frame pacing remain unverified.

## Four directions and the eastern foothills

The desktop skyline uses four distinct credited alpine photographs, rather
than relying on repeated silhouettes. Denali Buttress fills the western
sector and the Spires far-range photograph fills the opposite shoulder;
Mount Deborah and Far Titlis stay in their existing sectors. They share the
same dusk, haze and grade. Two distant virtual depths make nearer ranges shift more than farther ones as the camera travels, instead of pinning the photos to the lens. The handheld starting tier keeps two source images
for the background; it still wraps continuously rather than blanking a sector.

Alf's eastern vista adds Frostfold Hamlet and fictional honeyweed terraces
using two nearly 2K-wide alpha images. The cards are baked from the game's own
detailed timber and snow assets, have fixed outward-facing angles and sit on
their own shaped hillside shelves. No map changes, collision, crossing or
harvestable objects. Both platforms use the existing proximity streamer so
the new textures unload when all local cameras leave. A camera viewing the
hillside at an oblique angle sees the original meshes rather than two cards
swiveling together.

`tests/eastern_folds_qa.gd` checks finite card placement, the two new
footings, correct front orientation, no collision, texture residency and
release, and keeps the older distant room geometry under the roofs rather than above the city. `tests/eastern_folds_views.gd` captures the production east vista at
daylight and sunset and four compass headings from the same review point.

## Whole-map compass coverage

The close distant silhouette now varies continuously around the map as well:
icy folded hills to the north, sharper slate breaks to the west, a softer
east-facing cloud sea, and a lower, more open southern basin. This third
depth layer has no collision or map footprint. The skybox stays with the
actual outdoor player view; cave and special-scene lighting are not changed.

`tests/world_horizon_coverage_qa.gd` loaded all live atlas pins and checked
144 headings at each: 39 sites, 5,616 heading checks, including the moving
two-seat environment. These are analytical extent/seam checks. Separate
native compass renders visually check transitions, not every angle at
every landmark or the occluders in front of the sky.

### Alf’s detailed district and turtle bakes

Hearthgate and Farfold now swap their distant building silhouettes for
separate roughly 2K-wide bakes of the game's detailed market roofs, pagodas,
timber and snow. The original routes and retaining walls remain 3D scenery.
The old town materials stay available until the replacement textures are
resident. Inside the lookout's sightline, both versions use the same
switch condition; haze is a color grade and never makes whole buildings
transparent. Nearby clouds still cover low foundations naturally.

The visiting cloud turtle uses eight alpha views baked from the actual
high-detail cave turtle with its Ultra normal map, on a single mipmapped
4096×2048 atlas and a two-triangle camera-facing render mesh. It keeps its
previous orbit, cadence and bob. Its solid shell does not cross-fade into
the sky between views. Clouds still naturally obscure the lower portion;
the playable cave turtle is unchanged.

`tests/eastern_folds_qa.gd` also verifies all four scenic cards, the paired
fallback switch, unloaded texture references and both original causeways.
`tests/cloud_turtle_impostor_qa.gd` verifies all eight silhouettes, no
collision, original path/bob continuity and material inputs.

### Real photographed ridges and cloud footing at Alf’s

Alf’s close skyline now uses native 4096×942 and 3072×1603 images cut
from the credited National Park Service originals. The near crags and far
snow range occupy different world depths. In the usual lookout view the
new images replace the bare distant peaks while the original shelf,
retaining walls and pathways draw in front. Far-side and oblique views
retain their 3D fallback. Photos are shaded by the same dusk and weather
as the live valley and resident only near the lookout. No landforms
used for collision were edited.

A continuous opaque cloud core, rather than individual disconnected
puffs, covers the turtle’s complete oval. Only the outer cloud edge
feathers. The turtle’s head and upper shell keep their detail while its
low silhouette has no visual gap below. The orbit, motion, and windows
of the towns are unchanged. The full-orbit QA samples 5,184 coverage
points, and eight equally spaced phases were checked in native renders.

### Mountain seam and depth pass

The four existing photographs keep their own silhouettes and resolution.
The western far image now sits behind the nearer glacial image at their
overlap, both crop edges feather into the same air color, and the fill
ridge shares the far shell rather than following the camera. A little
erosion relief and a shallower bank handoff give the middle distance
more form without adding geometry, textures or image memory. The top
cloud field, day cycle and Bee-lantis sky configuration are unchanged.

The compass test checks the updated feather profile at both arrival and
raised/offset viewpoints (39 pins × 2 × 144 = 11,232). This measures
heading coverage, not photographic opacity or foreground occlusion.
The Alf's Plateau fixture supplies separate desktop Compatibility views
at day and sunset and the four cardinal directions. Phone and Steam
Deck frame pacing are not measured by these checks.

### Scene-specific outdoor profiles

The shared far photos keep the world continuous. A fourth, nearer
silhouette is weighted by each camera's world position and bearing:
Lantern Town gets open rolling basin shoulders, Glacier Overlook a
stepped glacial headwall, Mount Gloom a lower warm volcanic shoulder,
and Bear's Peak paired snow spires. Radial and angular feathers keep
approaches from snapping. The existing photo settings, playable
geometry, fog volumes, colliders, and Bee-lantis are unchanged. The
extra silhouette uses no texture, mesh, camera, or draw call.

Use `tests/regional_mountain_horizon_views.gd` under desktop
Compatibility for separate day and sunset renders at the four
coordinates. These are native scoped scenes: the lower two reuse
their production vantage builders, while the upper two sample actual
High Mountain terrain without their whole surrounding scene. An
optional second argument takes the absolute path to a baseline
mountain-weather shader for a matched comparison. No new device
performance result is implied.
