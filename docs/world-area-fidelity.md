# World area fidelity checks

The target is **10/10 against this game's concept art**, not photorealism.
Use the real-life references to inform how things fit together, and the game
art to decide which parts to exaggerate. Don't award points for adding
detail that does not change the read from a normal gameplay camera.

| Check | Points |
| --- | ---: |
| Recognizable silhouette and focal landmark, including from the approach | 3 |
| Logical terrain, local routes, entrances and connections | 3 |
| Place-specific materials, construction and atmosphere | 2 |
| Tells players what people or creatures do there | 1 |
| Reference-matched in-engine camera and verified local gameplay | 1 |

Review each area on its own. Keep the same camera when comparing a fix at
one point, and check a traveling camera before accepting a whole district.
Test collision, paths, pop-in and feature readability without removing fog
or snow. Desktop software-rendered captures do not certify Android FPS.

## Jade Valley terraces

The roofline is intentionally staggered, but this pass targets the narrow
lanes and places to stop. The lower and middle shop foundations follow
individually offset seats and angles; their old frontage rhythm is no
longer one row duplicated on every shelf. The tea landing tapers off the
stair corner into a stone court with feathered edges and a short downhill
drain. The main ramp and upper promenade stay the through routes. Separately,
the guildhouse construction checklist lives in
[Jade Valley Architecture](jade-valley-architecture.md).

## Current review

Scores are directional art reviews, not a promise that the whole map was
verified. A local Godot test is distinct from a phone or online test.

| Area | Current review | Largest gap to close |
| --- | --- | --- |
| Jade Valley terraces | 7.5/10 | Build a stronger alley-to-courtyard sequence and better connect the steps to the rock. |
| Bear landmark and switchback | 7.8/10 | Join the cheek and forehead masses into the glacial shoulder. |
| Bear's playable summit and gym | 8.3/10, reviewed separately | Stage belts and training gear as purposeful objects and give the ringside apron more shape. |
| Lantern Pass | 7.8/10 | Give the inn an active caravan routine and a usable interior. |
| Frostbite Monastery | 7.7/10 | Give the pilgrim stair a real inner hall and establish a stronger ridge silhouette. |
| Cloud Dock | About 7/10 | Break the long quay into layered landings and test more working crane activity. |
| Alf's plateau farm | About 8/10 | Improve the outside skyline and add more evidence of daily life around the homestead. |
| Honey Bog and Bee Cave | About 8/10 | Fit the entrance arch into continuous mountain rock and add more depth to its interior shelves. |
| Mount Gloom outer crater | 7.4/10 | Expand the silhouette of the ash column and tie its foot into the surrounding ridge. |
| Jadeite Exchange workface | About 7.2/10, up from 6.5 | Improve layered illumination and honey material in the wider hall; other mine rooms not graded. |

Other major locations, including Wind-Bell Fortress, Medusa's retreat/shrine,
the main hub and their connecting routes, should be reviewed and graded
from the current draft before claiming map-wide coverage.

## Dec. 18 regrade: water and rock pass

Reviewed against the existing art references and Godot evidence, with the same
3/3/2/1/1 rubric. Scores are judgments, not percentages complete. A scoped
camera comparison does not replace a full traversal or device test.

| Area | Regrade | What keeps it below 10 |
| --- | ---: | --- |
| Main hub | 6.9 provisional | Need a fresh commons approach render. Break up cliff and retaining-wall repetition without narrowing the lanes. |
| Jade Valley terraces | 7.5 | The quay has irregular shallows and embedded shale banks with unchanged collision. The alley-to-courtyard sequence and the way the steps meet the rock still need work. |
| East Gorge / East Terraces | 7.8 provisional | Bridge clearance and waterfall connectivity were verified. Give the exposed rock bands and water-to-bank edges more local variation from the walking camera. |
| Glacier Tarn and catchpool | 7.2 provisional | The inlet and outlet connect; matched Godot views show clearer shallows, patchier ripples and pale splash mist. The shape of the falling sheet and lower basin still needs a traveling-camera check. |
| Lantern Pass | 7.8 | Ground the market against broken rock beds; the inn still needs an independently verified interior. |
| Frostbite Monastery | 7.6 | Large exposed cliff faces are repetitive; no fresh ridge-to-inner-hall walkthrough. |
| Wind-Bell Fortress | 8.0 | Belfry round trips, rails and ring interaction verified; anchor the west rampart in broken stone instead of repeating broad bands. |
| Cloud Dock | 8.1 | Retain the live ferry gap, quay and boardwalk. A visible snowmelt source and recessed cliff channel could tie the stepped quays together. |
| Bear Peak landmark | 7.9 | Latest cheek and shoulder rock edits are in the branch, but the masses should read as one carved mountain from the approach. |
| Bear Summit ringside | 8.3 | Keep the thicker clouds. Fit the ring apron into uneven bedrock and drift rather than a clean platform edge. |
| Bear Cave gym | 8.0 | Dim gear and repeating vein patterns flatten the vault; work on rock variation, not an invented stream. |
| Bear Wharf | 7.6 | Give the cliff-side supports visible stone anchors. Keep the existing ferry approach and landing open. |
| Alf's plateau farm | 8.0 | Crop rows and roofs read; terrace and retain the plateau so it doesn't look like one smooth mound. |
| Honey Bog | 7.0 | The hamlet is rooted and traversable, but the margins still read dry; tie the cave outflow into stained roots and a broken, wet bank. |
| Bee Cave | 8.0 | Both heroes reached the Queen and returned without jumping after the visibility fix. The skylight and tunnel walls still repeat. |
| Jadeite Mine workface | 8.0 provisional | The rail route and timber structure communicate a working mine. Break straight honey edges and smooth rock away from the track. Other mine rooms are not regraded. |
| Mount Gloom crater | 7.4 | Connect the dark ash-cut face into its surrounding ridge; verify a traveling view on the rim. |
| Medusa Shrine spur | 6.6 provisional | The twin roofs and gallery read from the trail. The court still needs a walkable landing, better stone-to-cliff transitions and the concept's quieter moss and timber palette. Medusa's separate Jade Valley retreat is not graded here. |

Follow-up order: Honey Bog's cave-to-pool banks, then the repetitive cliff faces
behind Lantern Pass and Frostbite. Keep the open phone loading report separate
from the Bog art review until its trigger can be reproduced.
Do not trade route clearance or ferry access for a better still image.

## Dec. 19 coverage pass

The figures above are prior observations, not fresh checks of Astra's changes.
Regrade the playable Lantern Town street separately from the non-playable
skyline. For scenery, route points measure believable visible connections,
not whether the player can board or walk there.

| Area or sub-area | Score | Evidence and next check |
| --- | ---: | --- |
| Lantern Town south skyline | 7.4 provisional | 2.5 silhouette, 2.1 terrain/connections, 1.45 construction, 0.75 story, 0.6 QA. Exact skyline geometry from [Astra's commit](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/e399fe20718ab194f198c86770c6d61dca4bf987) rendered in an isolated Godot scene using the lookout position and aim. Six tiered neighborhoods and pagodas read clearly; break up parallel defenses and gabled roof repetition, and fit the terraces to irregular rock as in the concept. No integrated street, route, or device proof. |
| Lantern Town playable street and lookout rail | Pending fresh route grade | Source restores the lower street and adds a rail check; confirm both directions, rails and crossings with real characters on the exact revision. Do not use the separate Lantern Pass score. |
| Cloud Dock | 8.1 carried forward | Historical working quay and weather views. Differentiate the working berths and recess the snowmelt channel without narrowing the walkway. |
| Mount Gloom Wharf | 7.0 historical, separate from crater | Archived canopy, ore-yard and boarding lights show a distinctive look; dark foreground hides deck and route splits. Check contemporary approach in current lighting. |
| Distant docks | 5.0 historical, scenery only | Archived mooring view: silhouettes read, but both piers are similar and need visible cliff anchors. Check from normal lookout angles; don't add playable stops. |
| Bear Peak landmark | 7.9 carried forward | Cheek edits in source; fresh approach comparison needed to judge the glacier join. |
| Bear Summit ringside | 8.3 carried forward | Keep the thick clouds. Break up the flat snow apron outside combat. |
| Bear Cave gym | 8.0 carried forward | Dark gym reads, but a warmer sliver of light across practice gear would clarify its use. |
| Bear Wharf | 7.6 carried forward | Two riders and shelter loops tested earlier, not the extended return. Tie footings into the original cliff, then check low ferry arrival and both return routes. |
| Mine: Honeyvein Lower Works | 7.4 provisional | 2.35 silhouette, 2.5 terrain/routes, 1.3 construction, 0.7 story, 0.55 QA. [Exact room geometry and materials](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/11ce80aa46e84505fd776697cfb18b6e9d7f6c80/scripts/jade_honeyvein_lower.gd) in isolated Godot Compatibility; authored lamps plus fixture ambient, Standard optional detail. Both dry circuits had 390 total floor and clearance samples with no low/missing support or box overlaps, including the deck ramps. This is not a cart, live-character, or connection test. The drip visibly reaches the amber split and the loading deck gives the room a purpose. A [pool-only wet-bank material pass](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/64a95a9a464d2b8f834ed510fd61604db7cb47b2) softens the bright cut-out edge while keeping the original drips; all 390 route samples still pass. Some edges remain angular, and crystal roots still need bedding. The general Jadeite Mineshaft paintings guide the grade. |
| Mine: Cliffworks outdoor shelf | 7.6 provisional | 2.35 silhouette, 2.55 terrain/routes, 1.45 construction, 0.65 story, 0.6 QA. [Exact Cliffworks line and squall geometry](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/ba660fd6c178ba4de44450fc449e479d9f4bbcff/scripts/jade_cliff_line.gd) on a crop of the production elevation grid in Godot; stand-in terrain finish and daylight/fog, no vista scene or carts. All 106 lane samples had floor support; a close-to-floor box touched the deck collider at 39 samples, while the raised box cleared all 106. Confirm moving character grounding and station transitions in a full build. The alternating stone cuts, timber trestle and two bays read well. The local [brace footing pass](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/f3bdbad8a6f5a820fa0be3dc640dcc1ffd8a7796) seats the long timbers in bedrock sockets without changing the rail, deck, route, landing, or collider arrays. All 106 floor samples matched the baseline. 1,008 additional triangles in the existing rock mesh; no additional draw or collision body. Wider exposed shelves and the transfer-station silhouette remain unfinished. |
| Mine Route 3: Ash Adit | 7.2 provisional | 2.2 silhouette, 2.35 terrain/routes, 1.45 construction, 0.6 story, 0.6 QA. Isolated Godot render of [the exact Ash Adit source](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/ef50bf274d685cdee61541fe4f5af49025761269/scripts/jade_ash_adit.gd) with authored lamps, fixture ambient and Standard optional detail. The left lane had 57/57 continuous floor samples and no player-sized capsule overlaps at those samples; the scene did not include transitions, carts or actual characters. Warm light cues the Gloom end. Break the uniform bands into fractured basalt shelves and give the widened side pocket signs of mining without encroaching on the lane. General Jadeite Mineshaft paintings guide the grade; no dedicated Ash Adit concept was identified. |
| Medusa's NPC retreat | Pending separate grade | Do not assign the cliffside Shrine score to the NPC retreat. |

No Android performance claim. A grade is a judgment of concept fidelity, not
a percentage complete. Keep an explicit pending row rather than giving a
score to an unreviewed room or route.

## Cart routes and Cliffworks mountain follow-up

- [ ] **Make the outdoor rail bed read as a rickety railway, not a paved path.** Expose worn, uneven ties, open trestle bracing and small ballast pockets. The target is a track-only span with room to stand at stations, not a parallel public sidewalk. Keep the rail gauge, ride curve, wheel contact and boarding clearances.
- [ ] **Build and verify a hidden walking bypass before removing the open foot lane.** An old miners’ passage behind the Cliffworks rock face should link the lower railhead to the upper Ash Adit approach in both directions without using a cart or trespassing on its tracks. Keep boarding and the middle transfer on station landings. Entrance positions, physical separation, guidance, return travel and local co-op all need live checks before the exposed walkway is removed.
- [ ] **Overhaul the mountainside around Cliffworks.** Use the mountain-path concept for eroded faces, broken rock shelves, snow collected on ledges and trestles visibly anchored in rock. Review from the walking lane and a wider view; verify the route, nearby public trail, station landings and cart clearance before shipping.
- [ ] **Every cart path must lead to a named destination outside the mines.** Inventory all five authored shuttles in both directions. For intermediate stops, require a clear, playable transfer or onward route; a dead-end siding, scenery or an unsigned walk back to the exchange does not count.

| Current cart leg | Outside destination check |
| --- | --- |
| Great Hall to Honeyvein Lower Works | No outside destination on this leg in current source. Add a distinct, reachable world exit rather than counting the return to the Great Hall. Destination TBD. |
| Great Hall to Cliffworks transfer | Verify the portal to the open-air Cliffworks railhead and its connection to the ordinary mountain trail. |
| Great Hall to Ash Adit | Verify the handoff from the cart to the Mount Gloom exit. |
| Cliffworks lower railhead to middle landing | Verify a clear off-track transfer to the upper shuttle, with a signed way to the hidden bypass if the player gets off here. No stranded passengers. |
| Cliffworks middle landing to upper stop | Verify the signed route through Ash Adit to Mount Gloom and the return trip. |

Source inspection shows the intended legs; walk and ride them in a full build with live characters before marking the checklist complete.

**Old Survey Walk, prototype only:** The [isolated Godot blockout](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/b435c9cbb501dec232e9ddd8de510baab180e442/tools/prototypes/cliffworks_survey_walk.gd) climbs 12.5 m and opens into an old survey room. The central walking line had support at all 118 samples with no player-sized capsule overlap. It is not connected to the map; plan separate lower and upper station doorways and a middle escape access.

**Golden Honey Chasm direction:** Reveal a tall honey cavern with a detour to a small ring island. Keep the ring optional; the main wall trail climbs to a guarded, rickety crossing and exits toward Mount Gloom. A stationary eye tower sweeps a beam of light without combat. An original dramatic reveal cue should swell when the cavern first opens up and not restart every time the light crosses a player. The [isolated chasm scene](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/7fe0fd6c4fdd912eda69aba90f82af8e50cbb699/tools/prototypes/cliffworks_golden_honey_chasm.gd) has a 19.2-second cue, a fixed tower with independently sweeping light, an optional ring island and a separate guarded bridge. All 251 sampled points across the ledge, bridge, upper approach and island spur had support and clearance. This is not a map hookup or live pet/camera test; the ring is decorative, and the Mount Gloom landing is a placeholder. Do not disable the existing outdoor lane on this evidence alone.

**Linked traversal test:** The [connected Survey Walk and chasm prototype](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/11ce255ebd65d73c048821baf648431bcfe9ba08/tools/prototypes/cliffworks_linked_walkthrough.gd) joins the rooms on foot. A player-width test body crossed the whole main route in Jolt both ways, worked all four doorway transitions on temporary landing pads, and did not need the ring or a cart. The early floor triangles snagged the box; continuous ramp collision fixed that in the prototype. Existing station locations, live pets, local split-screen and the optional island route still need validation in Main. Keep the current walkway open.

**First off-track entrance survey:** The lower railhead's immediate sides are a drop, not a doorstep. Put the hidden mouth farther along the existing footway near `(-175.4, 159.0, -770.3)`, alongside its turn, with a short fitted apron and no trigger across the normal path. The cropped elevation sample is 0.35 m below the neighboring footway point; the surrounding footprint varies by roughly 1 m, so fit it to rock instead of placing it flat. At Gloom, the matching side landing near `(-224, 172, -910)` is flat at all sampled pad corners, about 16 m from the existing mine return trigger and roughly 14 m from the nearest lava pool edge. These are candidate locations only: check exact decorative colliders and safe co-op spawn offsets in the live map before activating them. Early western/eastern elevation trials preserved the rail layout but still read as broad smooth slopes at player height, so they are not in the game.

## Dolphin ferry circuit

**Source audit:** There is not a three-port loop today. [Cloud Dock's shuttle](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/4fa11751385a34fff97ed473ad7e40d7b1f3af72/scripts/ridge.gd) goes to the Summit Camp landing and back; it does **not** go to Bear Wharf. [Mount Gloom's shuttle](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/4fa11751385a34fff97ed473ad7e40d7b1f3af72/scripts/mount_gloom.gd) goes to Bear Wharf and back. [Each ferry has exactly two stops](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/4fa11751385a34fff97ed473ad7e40d7b1f3af72/scripts/props/dolphin_ferry.gd) and reverses after every arrival. Plan the new Cloud Dock → Mount Gloom Wharf → Bear Wharf → Cloud Dock loop, preserve Summit Camp as a signed feeder or separately decide where its existing players should land, and reserve one clear passenger berth per port before connecting new routes. Do not route through the pirate docks or turn their scenic dolphins into ferries. Actual docking clearance remains untested.

- [ ] Rework the three playable ports into a connected passenger loop. Start with Cloud Dock, Mount Gloom Wharf and Bear Wharf. The route must drop riders at distinct docks with a walkable arrival and a clear way to continue around the circuit. Keep distant scenery-only piers separate.
- [ ] Give every port a marked boarding side, clear disembark area, a holding berth, and separate approach and departure arcs. Keep enough clearance for dolphins to bank, flare and flap with riders aboard; do not park extras in the active flight corridor.
- [ ] Test every leg and a complete circuit in-game. Check approaches and departures against terrain, ropes, roofs, dock edges, other dolphins and player/camera envelopes. Test two riders, one player left behind, late boarding, disembarking, and returning to the start. No clip claims until tested in motion.

## Passage and connector dressing

- [ ] Walk every playable connector in both directions and list stretches that feel empty or repetitive. Start with the mine drifts and the mountain approaches between settlements, then the cave entrances, high passes and dock approaches. Mark the route and camera angle for each gap.
- [ ] Give each stretch one feature that belongs there: loading gear and survey marks in the mine, a wind shelter or lookout on the high trail, or ferry supplies and waiting passengers at a port. Use local rock, snow and water to frame it. Keep a few quiet stretches for pacing rather than carpeting every passage with props.
- [ ] Put discoveries and activity in side pockets, not down the center. Keep signs readable from both directions, preserve cart and ferry clearance, and test with two players before closing the item.

## New concept locations

Reviewed the five new images in StifflePets. These are placement proposals, not built locations.

| Reference | Map role and visual cues |
| --- | --- |
| [Cat Burglar Pirate Docks](https://drive.google.com/file/d/1HBJf0uDQnnskbajE5QmqpIPQPIl-fPgA/view?usp=drivesdk) | Hidden cliffside hideout with tiered timber decks, cranes, cargo nets and pirate pennants. Its dolphins are scenery only: no call, boarding, mounting, rider transfer or ferry-map stop. Give them a separate flight path disappearing into the cloud bank and never crossing the passenger corridor. |
| [Carl's Quiet Terrace](https://drive.google.com/file/d/1aHgwDoCyLVbYPCGhVNXY88_nJj4DdT8W/view?usp=drivesdk) | Try a small sheltered spur below Wind-Bell. Fenced green plots, a shallow stream and low bridges set it apart from the windy bell courtyard. Keep Carl's Wind-Bell appearance; design the terrace as his nearby retreat, not another copy of him. |
| [Casey's Tumbledown Tavern](https://drive.google.com/file/d/1az9yPckaHhDjIDGcawm_TC7P39qAuiYz/view?usp=drivesdk) | Use the existing tavern as the anchor, then fit the overhanging rock, waterwheel and lower river landing. Confirm where the stream comes from and drains before placing the wheel. |
| [Belton's Brassworks](https://drive.google.com/file/d/1fM9rJF7MbdFYqy6uyXi-KqVWqqSNmy6Q/view?usp=drivesdk) | Candidate for the mine-to-Mount Gloom approach: make the hoist, furnace and ore yard explain where the mine cargo goes. Leave a clear public route past the work area. |
| [Chasm Settlements](https://drive.google.com/file/d/1Pty1jWuOni1X3yBWJoqca1XFiTo9bG1D/view?usp=drivesdk) | Use lived-in hanging buildings, bridges and tiered ledges to fill an exposed gorge. Treat it as a public crossing outside the secret honey chamber, not as decoration all around the ring reveal. |

- [ ] Compare candidate placements against the map, weather transition and existing routes; check views and both walking directions before committing a new layout.
- [ ] Keep pirate dolphin launch and cloud disappearance visible from the hideout but independent of the playable three-port ferry circuit.

## Terrain fit before placement

- **Mount Gloom is the first fit check.** The existing [wharf](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/cdff41990686ad288fbadf4909c5b3a1244100b0/scripts/mount_gloom_wharf.gd) already has a load-bearing ore apron, weighhouse and crane on the freight side. Make Belton's Brassworks an expansion or redress of that working footprint, not a second factory dropped over the chasm. Keep the dry Ash Adit approach, lava crossings and passenger gangway open. The exact furnace footprint is not yet approved.
- **The loop needs authored dock headings.** The current Gloom gangway is aimed using the direction to Bear Wharf. A straight bearing to Cloud Dock would rotate that heading by about 90° and move the shore end of the same gangway 10.5 m, based on the current berth, saddle coordinates and the 7.43 m gangway offset. Give Gloom one fixed, terrain-tested terminal heading and approach/departure waypoints beyond the cliff, rather than facing the next stop from the berth. Preserve the current gantry and use an outboard holding arc, away from the volcano and the crane jib. This is a horizontal geometry check, not clearance for a live dolphin.
- **Follow water and elevation for the other concepts.** Casey's wheel requires a real upstream feed, wheel channel and downhill outlet, and the old tavern site is not a reason to invent water. Carl's quiet terrace belongs on a sheltered lower bench with a stream and gentle access from Wind-Bell. Put Chasm Settlements at an existing public crossing whose bridge ends have rock anchors. Keep the Golden Honey Chasm hidden under the route. Put the pirate hideout on a cloud-facing side pocket well away from the passenger ferry approaches, where a launch into open cloud reads naturally.
- [ ] Verify candidate heights and walkable connections in Main before placing permanent buildings. At the ports, test the swept dolphin wings, boarding decks and cameras, not just the flight centerline.

## Golden Honey Chasm: ring encounter

- [x] Import and preview the owner's [Mountain Snail (crawl)](https://drive.google.com/file/d/1jMNAODJ6uwTPVZia1XKRdGV28f3DbgFC/view) and [Golden Ring Slug (transformed)](https://drive.google.com/file/d/1XB6Y4E3M1Dlhqjg4xh_eax3lmPn7EBJi/view). The local review meshes use 15,000 triangles and one 1024px color texture apiece; the original OBJ uploads are unchanged. The source meshes are posed and unrigged.
- [x] Isolated prototype: 3,600 seconds of active room occupancy, freezing with nobody present or while paused. Local co-op counts time once, not per person. Progress and a partly played reveal round-trip in the state test; the unlock edge fires once. Two routes passed 240 island floor probes. The ring pulls in motes and lifts, the small shape turns bright white, the silhouette expands into Super Slug, and a light ring washes outward before the colors return.
- [x] Original instrumental countdown: 10 seconds of ’90s opener-style guitar and drums; ring lifts at 10.00 s, white hit at 11.75 s, and victory sting begins with the grounded flex at 13.40 s. Cue position survives a pause or save without replaying from the beginning. No vocals.
- [x] Cave polish: 1.25 s low-pass-to-full-band music fade, directional early reflections plus short diffuse cave tail, no change to cue points. Ring contact carries a crystal chime. Small and Super Slug overlap behind a gold-to-white granular dissolve; one spark burst instead of a blinking model swap. Retested the extended silent-out transition at 17.20 s. `cave_mix.py` reproduces the cue from the dry renderer WAV; video-only cave tone stays out of the Music cue.
- [ ] Connect the scene to the live Survey Walk route, actual player occupancy, save data and roster. Cave Super Slug is a grounded patrol NPC with a rigged walk and flex loop. Only player-controlled Super Slug can fly; animate the honey milk drink using the existing bottle design. The flight access rule was tested in isolation, not the flight movement or drink.
- [ ] Verify from the live game: empty room, leave/re-enter, reload, split-screen and roster pick. Check the single bright beat from both cameras; avoid repeated flashing and avoid stealing camera input. No new build.
- Prototype source: `tools/prototypes/golden_ring_slug/`. In that directory unzip both originals beneath `source/`, add a `source/.gdignore` and run `blender -b --python optimize.py -- Mountain_Snail` and `blender -b --python optimize.py -- Golden_Ring_Slug`. Keep source archives out of the repo. Import in Godot first. `test_slug.gd` runs headless; `showcase.gd` is a separate test entry, not loaded by Main. Set `SHOT_PATH` to an existing directory for captures.

## After the 10/10 map pass

- [ ] **Police officer's snow cone.** Animate the cop taking out a cone,
  scooping snow directly from the ground, and eating it like ice cream.
  Do not start the animation until the map fidelity pass is complete.
