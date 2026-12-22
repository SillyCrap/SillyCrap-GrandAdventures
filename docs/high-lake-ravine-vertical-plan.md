# High Lake: larger ravine layout
Status: isolated native-game draft; do not promote until remaining public-road and rail acceptance checks are resolved.

The scene reference is the snowy Great Wall-style bridge over a steep mountain
ravine: a tall rear waterfall, a distinct lower drop below an exposed minecart
trestle, cliffside shops, snow-covered woodland, and a walkable lake below.
The existing verified stage remains available while the larger layout is built.

## Elevation targets
- Keep the lake at **152.20 m** and retain its shoreline, exploration area and
  hidden Stiffles/Larry home.
- First vertical rebuild target: stone deck **168.58 m**, rail crest about
  **162.52 m**, lower waterfall crest approximately **161.96 m**, giving a
  **9.76 m** distinct spill into the lake rather than the current 1.76 m spill.
- Maintain the height of the rear cliff waterfall as a recognizable landmark;
  use a higher connected race plus a lower fed reach, not a floating ribbon.
- Preserve a real 6.06 m stone deck / rail separation and point the lower
  waterfall toward the lake. Keep the 12 staffed market locations on the
  stone deck's level. Retain the real forest, snow, lanterns and small rills.

## Route implications
- Refit the stone piers down to real ground. The earlier short piers must not
  float when the deck is raised.
- Retain the rail's buried transitions and the one visible wooden span.
  Regrade the southern dive and siding rather than leaving a near-vertical
  rail segment; keep the underground station concealed from lake views.
- Regrade the full south approach and the north road; do not simply move the
  bridge upward. Extend and reshape the existing rocky switchbacks to start
  from the raised north deck and reach the same dry lake landing.
- Regrade the north market pedestrian passage and its outer route to the
  mountain road. Keep both ends accessible. The mine lift remains a distinct
  future player-operated connection from Falls Arcade to the surface.

## Art targets
A continuous mountainous silhouette behind the two curved markets, localized
real rock relief and snow pockets, grounded dense trees, warm moving paper
lanterns, textured roofs, cloth banners, hoists, visible stream starts and ends,
wooden stream crossings, active characters and the second cascade mist.
Keep the real foot-tracking snow on ground and preserve dark wet stone at water.

## Acceptance before replacing the verified stage
- Walk the bridge and both shop rows from the original road and back; buy from
  all twelve sellers, walk the north tunnel both directions, and reach the
  lake and return without forced jumps.
- Run actual cart ride and 1,080 clearance probes. Confirm buried siding arrival
  and boarding floor; no ghost tunnel geometry or visible sides from the lake.
- Verify continuous water contacts from the upper source to the lower lake,
  true head/toe elevation, no water on the bridge decking, and no floating or
  intersecting support piers.
- Match the overview camera and a player-height shot. Verify photo terrain
  seams, supported props, tree roots and coverage, cloth/lantern appearance,
  flowing water, silhouette and daylight/dusk. Report untested device/network
  combinations; this is an early art pass, not concept-art equivalence.

## Raised native-game validation (Dec 21)
- Deck 168.58 m; rail 162.52 m; lake unchanged at 152.20 m. Upper crest 196.38 m, toe 163.36 m; separate lower drop 9.76 m.
- Native water test: six wet contacts, 16 deck support hits, no deck water false positives; 18 sampled rail locations with 2.71 m minimum dry clearance.
- Both six-shop streets and both directions of their north pedestrian passage passed live character walks. Latest market suite **41/41** after Frost & Frond received a solid masonry foundation extending into the cliff (9 interior support samples; all twelve sales passed). Two-way rocky switchback walk to the same dry lake shore passed, as did hidden-home screening and shoreline tree-root checks.
- Actual minecart delivered a passenger to the concealed siding (1418 live passenger ticks; no blocked clearance probes). Rail suite 12/14 before masonry addition: southern buried run 16.17 m versus existing 19 m target; Cliffworks transfer spacing 35.76 m versus existing expectation. Do not reduce acceptance just to get green tests.
- Remaining: direct old southern approach near RockAroundMine and northern public uphill tread still stall during real character walking. The new market and tunnel walks pass; a separate player walk from just beyond the upper tunnel mouth to the Bear road and back passed. Replacement south connection passed actual player walks in both directions from the old road to the stone bridge, using the full winding market branch. The direct legacy branch remains a separate cleanup item. Reproducible targeted route tests are tests/high_lake_market_south_link_qa.gd and tests/high_lake_market_north_link_qa.gd. Mine lift remains unimplemented. Device performance and multiplayer remain unverified.
- Bear ring stays at approximately 192 m, 40 m over lake. Terrain-triangle sightline check found a ridge hiding water from the boxing ring and Watch Terrace; an existing final-climb bend at (-75,-880) has a terrain-clear lake sightline. Actual rendered view not checked; do not move summit merely to accommodate crossing.
