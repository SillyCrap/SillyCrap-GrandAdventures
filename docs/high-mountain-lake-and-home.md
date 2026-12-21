# High Mountain lake and hidden stump home

This is the top-right pocket on the owner's map. Use the marked-up
north-up layout as the reference:

- **Green:** Snowmelt rises behind the western rock shelf and drops over
  34 m into a plunge pool, using the abandoned western road cut. The stream runs east from the pool.
- **Yellow:** The main trail now crosses the feeder on a north–south
  watchtower-and-arch stone bridge, replacing the old western loop. An
  unmarked route reaches the monastery and Jadeite Mine from below the basin.
- **Blue:** The creek passes **under the bridge**, widening into the lake
  **east of it**. It is one connected system, not a lake that drains off
  the far side of the road. The Glacier River spring elsewhere is unchanged.
- **Red:** A layered snow-pine forest rises beyond the east shore. Dense
  staggered evergreens screen the clearing instead of forming a uniform
  ring around the lake.
- **Purple:** The cottage is tucked into the northeast snow swamp.
  The approach bends behind trees; the little handmade sign only appears
  at the clearing. Mud and two shallow thaw pools surround a dry doorstep,
  with a few boards leading toward the outhouse. The stump house has warm
  windows, a half-built fence and a muddy table with one honey pot.

The roughly 40 m crossing bends over three open stone arches, with crenellated parapets and roofed
gate towers.

The cottage remains a discovery, not a map pin, checkpoint, fast-travel
stop, new quest or house interior. Existing story state is unchanged.

The lake, feeder, plunge pool and snow-swamp puddles use the existing
water contact system. Steep falling water does not act as a standing
water surface, and the bridge deck does not trigger splashes.

## Lower rail and bridge markets

The timber minecart trestle follows the lake-facing wall below the stone
walkway. It leaves Cliffworks by a short transfer, runs through the timbered
west bore, and emerges beside the arches. At the shore a separate siding
keeps cart boarding off the pedestrian route. The view eases toward the
falls only while an individual camera is on the moving wagon and idle;
touch, stick or mouse input immediately takes priority.

Each bridge approach has its own row of four storefronts, a stone sidewalk,
two short connections to the road, and a snowy evergreen backdrop. Trail
Treats, Slush Hut, Moss & Mugs and Cold Pickles have distinct keepers and
wares. Buy with the existing interact button; the other shops are scenic.
The vendors do not collide with players on the street.

`tests/high_lake_rail_qa.gd` checks the transfer, rider envelope and real
cart arrival. `tests/high_lake_market_qa.gd` checks the shop rows, curb
grades, grove coverage and one controller purchase at each staffed shop.
