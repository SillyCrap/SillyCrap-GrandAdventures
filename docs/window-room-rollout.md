# World windows: baked room depth and light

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
  audit, including the tavern, club, Bee-lantis,
  and the Spires interiors. No universal material swap.
- One opaque shader on the window plane draws a side wall, floor, baked
  backdrop and foreground ledge. The view ray is per camera, so two seats
  do not overwrite each other's perspective. Existing frames and lattice
  stay in front. A passing shopkeeper briefly appears behind the ledge; it is not a
  new NPC. A soft light inside the room lifts at dusk.
- The actual DayCycle low sun drives the color of the room, with a small
  snow/blizzard adjustment. Day brings softer cool light; at dusk the
  shade glows and the room warms. Outside Jade tea galleries get one small,
  fading, shadow-free light per building, not a light per window.
- Pane-local weather stays fixed to the glass when the room shifts.
  Low river panes collect irregular soot and grit below the clear center.
  At the monastery elevations the upper and side edges pick up frost.
  One lower pane in each Jade tea gallery and the Lantern cookshop windows
  can show dried amber honey rather than using that finish everywhere.
- The room and occupant atlases have mipmaps; no secondary camera, viewport,
  transparency pass, or room geometry runs in the game. Existing doors, collision, roofs
  and interior entry points are unchanged.

## Custom windows: Cloud Dock and Bear Wharf

- Cloud Dock's covered dispatch hall now looks into a freight clerk's room:
  a crossing chart, timber shelves, a crate and a coil of rope. A ram
  dispatcher inspired by Dockmaster Wu passes by the chart; it is baked
  art in motion, not a new NPC or a change to Wu's route. The real public boarding aisle stays open. The high monitor
  remains a glowing screen rather than showing a tiny duplicate room.
- The Bear Wharf refuge's two existing backed windows show a practice belt, a cook pot, a pack and a bedroll. A bear moves
  through the room.
  Exterior frost is stronger here
  than at the dispatch hall. The shelter and its access path remain real;
  no sightline into the walkable shelter was filled in.
- The art uses two additional panels in the same shared window atlas. Each pair of panes shares one set, with offsets derived from their actual spacing and the same clock for the passing figure. The Chick Camp facade panes use the same anchored scheme.
  `tests/window_harbor_sites_qa.gd` verifies both room variants in the
  playable world. For tighter render budgets, `tests/window_harbor_crop_views.gd`
  captures each production harbor builder with a cropped terrain backdrop;
  those images are site previews rather than full-map screenshots.

## Set the glass into the frame

Cloud Dock, Bear Wharf and Chick Camp put the pane behind the timber
surround. The physical reveal overlaps and hides the perimeter from
oblique views; frost and grime stay inside it. This is render-only trim,
not a door, collider, or change to the available aisle.

At Cheeks's camp the backed front panels show textured bunks, drill pennants,
and a passing cadet. The middle door still looks into the real
six-nest room. One small local lamp warms that room at dusk; it is not
a room-sized light leaking over the camp.

## Stage the rooms once, light them in the world

The backgrounds are Godot renders of separate sets built with existing
wood, stone and fabric materials and real in-game furniture. Each set
has its own dressing: ceramics, dry-goods boxes, a dispatch chart, a
refuge stove, or the roost bunks. Occupants are separately baked from the
existing animal models under the same neutral light. The shader gives
the walls, ledge and occupants different depths, occludes the occupants
behind the ledge, and grades them together to fit the local palette and
day cycle. Frost, grit and dried honey remain on the near glass. The
temporary sets and cameras are not packaged with the game.

## One room, multiple views

Closed buildings should show a consistent layout through their windows, not
independent copies of a room. The octagonal pagoda template now gives each
floor a single gallery with one stair housing, one scroll cabinet and one
ledger table. All eight panes look into that same physical set. Glass sits
behind the joinery and picks up dirt or frost according to altitude.
The transition uses the same world daylight value as the house windows.
This applies to Lantern Town, Jade Valley, Honey Bog, the Terraces and the
high city crown. It does not change the tower's routes or collision.
The shared closed-house template and Lantern market facades now use one
furnished interior per story too, as do the closed Lantern Pass and Frostbite shelters and Wind-Bell stock houses. Jade River's larger side casements and
front windows see the same room (narrow granite vents are still vent
blocks). Honey remains confined to the selected near panes. The interior
is one small mesh and the glass one batch per building; no new colliders
or per-window lights. A lit pane alone is not proof the room agrees with the other views.

## Specialty landmarks

Bee-lantis pagoda towers retain their wax-and-bronze eaves but no longer use
emissive sticks for windows. Each tier has six inset windows into one
furnished gallery; the skyline uses two batches for all of those rooms.
The largest woven hives also share one upper shelf alcove between paired openings. Hive entrances and gate collisions are unchanged.
The Brassworks' closed loft uses all twelve old openings into one store
room; the playable workshop below has not been covered with fake glass.

The Jade upper guilds, upper passage links and enclosed cedar annex now
have shared interiors behind the original arches and timber divisions.
The Crooked Main Street lofts use shared storage rooms while the already
walkable workshops remain unchanged. Both faces of each Cloud Dock
clerestory look through to the same roof framing. The Cat Cargo Shed's eighteen openings are cut in the original imported
mesh material using a surveyed depth and outline for each window. Its
roof, balcony, stone base, texture and collision are retained. Jade’s imported cottage and tall house also keep their roofs, textures and physics, with one actual furnished room per floor. The cargo panes
look into one timber cargo room from all four sides. The All-Seeing Eye's
twelve slit windows now look into three shared watch galleries without
altering the eye or collision. The live Bee-lantis arrival explicitly
installs its gallery meshes, not only the preview scene. Eastern Vale
skyline houses use tiny, day-responsive shared interior silhouettes in
their existing scenery batches; they're not separate map destinations.

## The strip below Lantern Town

The ten shops along the walkable lower street have 26 glazed openings
into their existing shared interiors. The separate city below the south
lookout now also has physical room silhouettes: 322 distant houses use
one instanced shell and the five towers share a single interior batch.
Each shell has open apertures on its four faces around one room. The
small north Chasm signal loft also has an inset window into its loft;
the real walk-in rooms beneath it were left alone.

## Coverage and intentional exceptions

The current non-enterable window pass includes the imported Jade cottages,
Cat Cargo Shed and the All-Seeing Eye as well as the authored towns.
The Cloud Dock chandlery is an open-sided stall with no windows. Ridge
Post, 2 Spoons, lower Ridge workshops, the penguin houses, tavern and club
are open or walk-in, not closed buildings for this pass. Shrine screens,
furnace openings, granite vents and lanterns are not clear glass and keep
their intended appearance. The distant Eastern Vale houses retain a
single scenery batch per settlement and have real shared room silhouettes
behind their tiny windows rather than per-window lights.

The assembled mountain regression detected 651 installed window planes
at startup with two local seats; the live Bee-lantis arrival separately
checks its 314 windows. The native checks also preserve the Eye and cargo
colliders, compare imported mesh/texture identity, and traverse the
existing Ridge workshop approaches. Godot Compatibility is verified;
Android handset frame rate is not part of this check.

## Checks

`tests/window_room_qa.gd` checks the live templates' bindings and Dawn →
Dusk → Dawn behavior. With a display and output directory after `--`, it
captures the actual shader at matching light/view pairs and a side view.
`tests/window_world_qa.gd` checks template coverage in the assembled map
with two local seats and rapid day-cycle probes. It is not a device frame
rate benchmark.

Technical reference: [Godot spatial shader built-ins](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html).
