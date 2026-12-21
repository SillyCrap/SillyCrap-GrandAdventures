# World windows: painted room depth and light

Direction: give buildings responsive windows across the world. Use a fake
room only when a building is a closed shell. If a window already looks into
a real walk-in room, light the real space and keep its sightline. Preserve
opaque shutters, hanging paper and shrine screens where the design calls
for them.

## First rollout

- Shared closed village-house template, snowy market facades, Jade River
  guild/tea/dry-goods joinery, Lantern Pass and Frostbite closed shelters,
  and the Wind-Bell stock-house template. Narrow stone vents and already
  opaque screens remain separate. Custom destinations still need a window
  audit, including the tavern, club, Bee-latis,
  and the Spires interiors. No universal material swap.
- One opaque shader on the window plane draws a side wall, floor, painted
  backdrop and foreground ledge. The view ray is per camera, so two seats
  do not overwrite each other's perspective. Existing frames and lattice
  stay in front. The tea variant has a brief passing silhouette, not a
  new NPC actor. A hanging lantern sways and its light lifts at dusk.
- The actual DayCycle low sun drives the color of the room, with a small
  snow/blizzard adjustment. Day brings softer cool light; at dusk the
  shade glows and the room warms. Outside Jade tea galleries get one small,
  fading, shadow-free light per building, not a light per window.
- Pane-local weather stays fixed to the glass when the room shifts.
  Low river panes collect irregular soot and grit below the clear center.
  At the monastery elevations the upper and side edges pick up frost.
  One lower pane in each Jade tea gallery and the Lantern cookshop windows
  can show dried amber honey rather than using that finish everywhere.
- One shared authored SVG atlas with mipmaps; no secondary camera, viewport,
  transparency pass, or room geometry. Existing doors, collision, roofs
  and interior entry points are unchanged.

## Custom windows: Cloud Dock and Bear Wharf

- Cloud Dock's covered dispatch hall now looks into a freight clerk's room:
  a painted dolphin crossing chart, route pins, manifest, drawers and a
  loop of rope. A ram dispatcher inspired by Dockmaster Wu checks the chart; it’s an
  ambient animation, not a new NPC or a change to Wu's route. The real public boarding aisle stays open. The high monitor
  remains a glowing screen rather than showing a tiny duplicate room.
- The Bear Wharf refuge's two existing backed windows show old practice
  gloves, a kettle and a folded blanket. A bundled bear warms up with a mug.
  Exterior frost is stronger here
  than at the dispatch hall. The shelter and its access path remain real;
  no sightline into the walkable shelter was filled in.
- The art uses two additional panels in the same shared window atlas.
  `tests/window_harbor_sites_qa.gd` verifies both room variants in the
  playable world. For tighter render budgets, `tests/window_harbor_crop_views.gd`
  captures each production harbor builder with a cropped terrain backdrop;
  those images are site previews rather than full-map screenshots.

## Set the glass into the frame

Cloud Dock, Bear Wharf and Chick Camp put the pane behind the timber
surround. The physical reveal overlaps and hides the perimeter from
oblique views; frost and grime stay inside it. This is render-only trim,
not a door, collider, or change to the available aisle.

At Cheeks's camp the backed front panels show straw nests, drill pennants,
and a little cadet saluting. The middle door still looks into the real
six-nest room. One small local lamp warms that room at dusk; it is not
a room-sized light leaking over the camp.

## Checks

`tests/window_room_qa.gd` checks the live templates' bindings and Dawn →
Dusk → Dawn behavior. With a display and output directory after `--`, it
captures the actual shader at matching light/view pairs and a side view.
`tests/window_world_qa.gd` checks template coverage in the assembled map
with two local seats and rapid day-cycle probes. It is not a device frame
rate benchmark.

Technical reference: [Godot spatial shader built-ins](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html).
