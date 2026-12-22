# High Mountain lake and hidden stump home

This is the top-right pocket on the owner's map. Use the marked-up
north-up layout as the reference:

- **Green:** Snowmelt rises behind the western rock shelf and drops over
  34 m into a plunge pool. The drop is roughly 30 m closer to the bridge
  than its previous position, with the broad face turned to the crossing.
  The retired western road stays gone. The stream runs east from the pool.
- **Yellow:** The main trail now crosses the feeder on a north–south
  watchtower-and-arch stone bridge, replacing the old western loop. An
  unmarked route reaches the monastery and Jadeite Mine from below the basin.
- **Blue:** The creek passes **under the bridge**, widening into the lake
  **east of it**. It is one connected system, not a lake that drains off
  the far side of the road. The Glacier River spring elsewhere is unchanged.
- **Red:** A layered snow-pine forest rises beyond the east shore. Dense
  staggered evergreens screen the clearing instead of forming a uniform
  ring around the lake. Smaller, slope-seated pines and snow shrubs make
  up the lower understory. Patchy shore ice rims the shallows without
  obstructing the existing paths or changing water contact. The southeast
  walking route alternates snowdrifts, thawed mud, and sheltered tufts of
  winter grass. The drifts share a small local snow map, so ordinary
  footsteps compact a trail but mud and open water do not. Off this trail,
  a child-sized snow fort has solid walls, a walk-in gate, a little flag,
  and a crowd of snowmen. Two young penguins take turns tossing a snowball;
  the penguins and their snowmen do not block players. Snowmen wear a mix
  of felt brims, knit beanies and a snow-dusted top hat. Three rat pups
  chase each other out of the woods near the south shops and back again,
  well away from the hidden home. A ram visits the lake lookout, while
  Mallow sneaks off with a top-course fort block. Mittens and Pebble
  replace it, and the gag repeats without changing the fort collision.
  The gate, courtyard and getaway route use the same packed-footprint
  snow as the east bank; Mallow and the penguins leave their own prints.
- **Purple:** The cottage is tucked into the northeast snow swamp.
  The approach bends behind trees; the little handmade sign only appears
  at the clearing. Mud and two shallow thaw pools surround a dry doorstep,
  with a few boards leading toward the outhouse. The stump house has warm
  windows, a half-built fence and a muddy table with one honey pot.

The roughly 40 m crossing bends over three open stone arches. Solid masonry
runs through the full depth of the arch vaults, with continuous crenellated
parapets and roofed gate towers above. The visible waterfall curtain fans out
across the cliff behind it. A taller, layered mountain shoulder sits behind
the source, outside the neighboring mine and Gloom Wharf approaches.
A distant 2D layer reuses the NPS winter Grand Teton photograph already
credited in [the scenic asset sources](../assets/scenery/alf_east_parallax/SOURCES.md).
It has no collision; the 3D ridge, feeder, plunge pool and bridge stay real
and depth-occlude it. The exposed 3D walls use uneven bedrock shelves,
fractured buttresses, patchy snow on ledges and reused rock-kit talus.
Their scanned stone and powdered snow come from the existing asset bank.
The new faces are render geometry, with the original terrain still governing
collision. A small wind-borne spray plume drifts to the bridge,
and positional falls audio reaches the crossing. The bridge remains dry
for gameplay; the under-bridge channel still carries water east.

The cottage remains a discovery, not a map pin, checkpoint, fast-travel
stop, new quest or house interior. Existing story state is unchanged.

The lake, feeder, plunge pool and snow-swamp puddles use the existing
water contact system. Steep falling water does not act as a standing
water surface, and the bridge deck does not trigger splashes.

## Lower rail and bridge markets

The timber minecart trestle follows the lake-facing wall below the stone
walkway. It leaves Cliffworks by a short transfer and runs through the
timbered west bore. It emerges from a rock portal next to the arches and
drops into a low cut under the existing south market hillside. The
approach drops through an underground bend so the far siding cannot be
seen straight through the opening. The north entrance remains carved into
its existing mountain bank. Both boarding platforms
are covered and separate from the pedestrian route. The view eases toward the
falls only while an individual camera is on the moving wagon and idle;
touch, stick or mouse input immediately takes priority.

Each bridge approach has four storefronts, a winding stone sidewalk and a
snowy mountain shoulder. Both rows sit on the bridge's 160.58 m deck
datum. Flat connectors lead from the bridge towers to each row, while the
remote approaches slope back to the original mountain roads. The
fronts mix recessed lattice windows, deeper roof brackets, snowy eaves,
varied upper storeys and chimneys. Lantern posts and irregular wind-packed
drifts flank the path but stay out of the walking lane. Trail
Treats, Slush Hut, Moss & Mugs and Cold Pickles each have a keeper, as do
Frost & Frond, Snowbell Supply, Pine Post and The Sleepy Lantern. Each open
counter has its own stock, gold price and purchase response. Moss & Mugs
serves honey hot cocoa. Six walkers and couriers move at each end, and
sixteen hanging paper lanterns frame both rows. Warm light spills only
from a few lanterns at dusk. Footsteps pack the snow beside both sidewalks,
but not the stone or the timber crossing decks.
The terrain supports both market terraces. Textured, terrain-seated GLB
outcrops break up the exposed cliff shelves on both sides, and scanned
rock and relief textures are projected in world space rather than
stretched across the rock faces.
A narrow, curved sidewalk crosses two visible snowmelt rills on small
wooden bridges; the rills disappear into stone drains downhill.
The vendors do not collide with players on the street.

`tests/high_lake_rail_qa.gd` checks the transfer, rider envelope and real
cart arrival. `tests/high_lake_market_qa.gd` checks the shop rows, curb
grades, grove coverage and one controller purchase at each staffed shop.

## Northwest lakeshore shortcut

Just past the bridge's north gate, follow the small Lake Trail sign east
onto a roughly 42-meter contour trail. The embedded stone slabs and scree
are shallow, so the terrain under them stays the walkable surface. The
trail bends down to a dry shelf beside the lake and does not point toward
the hidden home or add a marker for it. The older east-bank approach remains.
The ground material replaces the flat snow along this trail with scan-textured,
wind-packed powder. Boots pack the powder,
not the gravel. The shore trees are rooted after rotation by sampling each
of the four trunks; stands that do not fit move to a dry shelf or are skipped.

## Bridge revision checklist

- [x] Fill the bridge body with closed, full-depth masonry vaults while
  keeping the three water openings clear.
- [x] Build a wider whitewater curtain on the full drop behind the bridge.
- [ ] Finish matching the waterfall to the concept from the main approach:
  hide the feeder lip behind rock and keep the plunge pool easy to read
  without changing the lake level or the existing channel.
- [x] Enclose the minecart on both sides of the exposed lower trestle.
- [x] Rebuild the eight shop fronts without moving the seller counters.
- [x] Light the winding paths and bank deeper snow away from foot lanes.
- [x] Reseat the pines and reject unstable or buried placements.
- [ ] Walk the bridge and market approaches, check all four sellers, and
  ride the cart through both mouths with the real Godot scene loaded.
