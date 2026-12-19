# Grand Adventures: running work checklist

This is the shared handoff for humans and coding assistants. It tracks what is open, what has evidence, and what can safely be picked up next. Keep it on `main` so work on separate branches doesn't create separate backlogs. Use the [concept-art scorecard](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/dot/post-preview23-fixes/docs/world-area-fidelity.md) for area grades and detailed art notes, not as a second queue.

## How to use it

1. **Read the latest `main` copy** and check the linked branch or PR before changing game files. Search by ID and update the existing item instead of creating a duplicate.
2. **Claim the item** by changing its status to `In progress` and recording the worker, branch or PR, and what they intend to touch. Don't work over an active claim; coordinate or pick an independent item. If you stop, leave the next concrete step and release the claim.
3. **Record evidence.** Give the tested commit or build, scene and route, platform/renderer and player mode, plus a screenshot, clip or test result when useful. Be explicit about the level of proof: source inspection, isolated Godot scene, live game, or physical device. Screenshots don't establish frame rate. A fidelity score is not percent complete.
4. **Close only what was verified.** A prototype stays `Prototype verified`. Work in an open PR stays `Review / verify`. Move an item to the completed table only once its acceptance check passes and its fix is in the intended branch or build. Keep the evidence link. If an item regresses, reopen it under the same ID.
5. Keep checklist updates small. Re-read before writing if another worker may have updated it. This checklist isn't permission to merge feature PRs, replace someone else's work, or publish an APK.

**Status key:** `Open` = available; `In progress` = claimed; `Prototype verified` = isolated evidence, not active in the game; `Review / verify` = check linked code before treating as done; `Blocked` = named prerequisite; `Later` = deliberately deferred.  
**Priorities:** P0 blocks exploration or progression; P1 is a major fix or feature; P2 is polish or expansion. Ordering within a priority is a recommendation, not a release promise.

**Quick access:** [Refresh the atlas flyover screenshots](ATLAS_SCREENSHOTS.md) from the current game checkout after a world change.

## Build handoff for AI agents

- **Use `main` for shared fixes.** Push each tested, authorized fix as it is ready. Check the remote commit and affected files on `main`, then leave its commit link and test evidence on the item below. Sync before each push and preserve other agents’ changes. Call out a blocked push or unintegrated prototype explicitly.

- [PR #71](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/71) merged into `main` at `42a9b6c`. The tested revision passed 135/135 desktop Godot gameplay checks using already-imported Preview 23 assets. This is not a clean source import, Android hardware test, or performance benchmark. No new APK or tag was produced.
- The owner uses GitHub Free. [The post-merge Actions run](https://github.com/SillyCrap/SillyCrap-GrandAdventures/actions/runs/50532857695) and its retry were blocked before any steps by GitHub's account billing/spending-limit check, as shown in the owner's run annotation. This is not a Godot test failure. Do not repeatedly rerun hosted Actions while this block is unresolved, or assume a paid upgrade is wanted.
- For clean validation, use a signed-in full checkout of `main` or a complete source archive (including any required large-file assets). Run the clean Godot import, gameplay suite, and localhost co-op checks outside Actions. Keep Preview 23 as the current APK; don't publish or tag a replacement without a new request.

## Start here: traversal and regressions

| ID | Priority / status | Work | Acceptance / handoff |
| --- | --- | --- | --- |
| MAP-01 | P0 · Review / verify | Invisible wall and return lip on the first dolphin route | Reproduced the return stall in Preview 23's assembled game on desktop Godot. On [the follow-up fix](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/67224d7d739bda5bb54d185ddaa8882c2bbcd73c), Stiffles and Larry rode Cloud Dock → Summit Camp in local split-screen and each walked the lip out and back without jumping. Existing flank barriers held in the terrain fixture. Not merged or retested on Android. |
| MAP-02 | P0 · In progress | Honey Bog sometimes appears as missing terrain or floating props on Android | Preview 23's assembled world passed 108 floor probes and an actual Stiffles walk from the Jade-side approach to Bee Cave in desktop headless Godot with mobile-budget logic enabled. No collision gap on that route. Android rendering/memory and the cave-to-Bog direction remain unverified. [Repeatable route probe](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/35ee93fd90a8dcfb2f7e1ff914ccfc183578c369/tools/prototypes/preview23_live_route_probe.gd). |
| MAP-03 | P0 · Review / verify | Bee Cave gray layers and entrance clipping | The gray layer was reproduced in Compatibility. The [irregular cleft](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/57ebdbdce64d04de3a872dd7b97fafa7d3a0fec4) improved the silhouette and passed desktop walks. Current art pass: recess the opening beneath continuous fractured cliff columns, ground the floating pine shelves, and seat irregular honeycomb pockets and amber runoff into the rock. The [review-branch pass](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/7196e16ce4e6f45d56584a6a23223a29fec62641) passed the Queen's court, West Pass and Honey Bog checks; not yet in a shipped build. Keep the new silhouette, runoff and grounded pines. Defer finer rock treatment to ART-01. |
| MAP-04 | P1 · Review / verify | Steps, snow patches, hovering trees and missing railing collision | Astra on `main` added collision to the new switchback rails in [e25418b](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/e25418b4121f9096e653efdc1bed19bc41ee6216). All 81 spans passed from both sides. Minimum centerline clearance was 2.76 m. Also check the stairs and Jade Valley. Walk without jumping through intended paths, keep solid railings from being pass-through, and don't introduce new invisible barriers. Audit other walkways after the named spots. |
| COOP-01 | P1 · Review / verify | PC mouse-look, controller leave, and pause without stopping other players | Verify actual mouse input on PC; join/leave reliably and independently pause a player in local co-op. Test both views, input focus and NPC handoff. Track LAN issues separately. |
| COOP-02 | P1 · Review / verify | Larry's solo follow distance and penguin recovery | Let the companion wander nearby; rescue only in solo with separate penguin holds. Reserve fog teleport for a hard-stuck fallback. A human-controlled Larry is never moved by this system. |
| COOP-03 | P1 · Open | Bear gym unlock across LAN devices | Verify the host and guest share this specific unlock; don't infer general networking failure. Check reconnect and preserve solo/local split-screen behavior. |

## Map, routes and gameplay under development

| ID | Priority / status | Work | Acceptance / handoff |
| --- | --- | --- | --- |
| MINE-01 | P1 · Prototype verified | Connect Cliffworks → Survey Walk → Golden Honey Chasm → Mount Gloom in the live map | The [linked Godot prototype](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/11ce255ebd65d73c048821baf648431bcfe9ba08/tools/prototypes/cliffworks_linked_walkthrough.gd) passed both directions with a proxy. Fit the real landings; walk both ways with actual characters and local co-op, without carts. Keep the optional ring off the main route and the eye tower stationary, beam only. |
| MINE-02 | P1 · Blocked by MINE-01 | Make the exposed Cliffworks span track-only and rickety | Keep the current foot lane until the bypass passes in the live map. Open up the trestle visually and weather the ties without changing rail gauge, wheel contact, or station clearance. |
| MINE-03 | P1 · Open | Make mine progression and all cart destinations clear | Audit all five shuttles both ways. Give Honeyvein a meaningful external exit and sign transfers; players must know how to progress through the mines. Check first-arrival cart calls, red = out of position, green = calling, and safe boarding separately. |
| SLUG-01 | P1 · Prototype verified | Bring the ring encounter into the game | [Follow-up prototype](https://github.com/SillyCrap/SillyCrap-GrandAdventures/tree/4c5bbb02698beb0f18cde4f0fe026923598e5685/tools/prototypes/golden_ring_slug): one hour of occupied room time; saves pause/rejoin progress; ten-second original instrumental cue with cave echoes and a white particle reveal tested in isolation. Wire actual room occupancy, save and one-time roster unlock. Test two players without double counting. |
| SLUG-02 | P1 · Open | Rig the cave patrol/flex and playable Super Slug | Cave NPC walks and flexes but never flies. Playable Super Slug can fly and drinks honey milk. Rig and test those moves, controls, roster selection and save/reload; a prototype ability flag is not a movement test. |
| DOCK-01 | P1 · Open | Build the Cloud Dock → Mount Gloom Wharf → Bear Wharf → Cloud Dock passenger circuit | Keep a workable Summit Camp feeder. Give each port a fixed berth heading and room for at least three dolphins at the long quay as intended; verify boarding, full circuit, wing and camera clearance, and two riders. Don't include scenery-only dolphins. |
| DOCK-02 | P2 · Open | Dock identity and distant traffic | Expand small-feeling waterfronts with tiered piers and freight activity; ropes and bells move, with restrained audio. Distant and pirate-cat piers remain unboardable; pirate-cat dolphins fly away into clouds on their own paths. |
| ART-01 | P1 · In progress | Mountain silhouette and rock depth | Dot / `dot/post-preview23-fixes`: Cliffworks footings verified in a fixture. Continue eroded rock shelves and overhangs across Cliffworks, Bear and Gloom. Treat silhouettes, seams and non-repeating rock from the walking camera, not just with normal maps. During the mountain-wide overhaul, revisit the Bee Cave cliff: reduce the large uniform facets with finer erosion, layered fractures and rock/snow transitions while retaining the recessed entrance, grounded pines and visible feeder to Honey Bog. Keep thicker Bear Summit clouds. |
| ART-02 | P1 · In progress | Regrade every area toward the concept art | Dot / [area scorecard](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/dot/post-preview23-fixes/docs/world-area-fidelity.md). Recheck playable Lantern Town separately from skyline, Medusa retreat separately from shrine, and every unreviewed connector. Record honest area scores and evidence. |
| ART-03 | P1 · Open | Water, honey and snow continuity | Trace visible sources and outlets, breakup/foam and splash at rocks, correctly paced honey, convincing snow coverage and buildup against buildings/rocks, and natural edges on all walkways. Verify movement and camera clearance, not only stills. |
| ART-04 | P2 · In progress | Fill empty connector passages and fit new concepts to terrain | Astra on `main` added switchback edges (`149f01b`) and ore arches (`dffa905`, cart clearance passed). Bee Cave pockets [6166aee](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/6166aeec81afd33a329c252b1acece524c60fd3d) passed ramp and shelf clearance. Both heroes reached Gloom on foot in the split party check. Use quiet spaces and intentional side pockets. Fit Carl's terrace, Casey's waterwheel tavern, Belton's Brassworks, the public chasm crossing and the scenic pirate docks to existing slopes/water/routes; don't duplicate NPCs or block through routes. |
| ART-05 | P2 · Review / verify | Wind-Bell cast and settlement identity | Check actual Carl (flirting cow) is at Wind-Bell, not a mule or duplicate. Verify Baozi's replacement vendor slot and no missing service. Preserve mixed hub and distinct animal settlements. |
| PERF-01 | P1 · In progress | Render distance, terrain chunking and frame pacing | Astra on `main` through `d569fab` (26 targeted gameplay checks passed locally against the integrated terrain, snow and camera changes). Five views passed headless and rendered together in software at 960×540, shadows off and render scale 75%. 1280×720 with full shadows exhausted memory. [d1b1b32](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/d1b1b3260e54d64a83708962ed1dfb641b1afe4f) passed headless quality and leave checks. Bridge batching under test. Review [PR #67](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/67). Compare the same route and camera on PC and Android; measure frame times, submitted geometry and memory. Don't use screenshots or software rendering as proof of a device fix. User asked not to prioritize tuning their specific phone over work on the world. |
| BOG-03 | P1 · In progress | Show the Honey Bog from outside and clarify its source | Use low local mist over honey basins, visible from Jade Valley and the upper approach before crossing the bog boundary. Keep weather and screen tint separate, paths readable and distant views stable; check Compatibility and split-screen. Keep the east cave seep visibly connected downhill to the bog. [Story continuity](#grand-bee-latis--bee-01). |
| BEE-01 | P1 · Open | Add the postgame city of Grand Bee-latis | True Queen Bee ending opens a separate Bee Cave gate. Preserve the normal cave routes and the save; reveal an explorable city ruled by queen bees. [Reference and implementation notes](#grand-bee-latis--bee-01). |
| ATLAS-01 | P1 · In progress | Illustrated mystery locations on the world map | Astra on `main` is scoping discovery notices to individual player views. Ten discovery plates open on the chart, with eight separate plans-only references. Grounded discovery, browsing and local split-screen passed through the desktop pause menu. No new APK. |
| ATLAS-02 | P1 · Review / verify | Replace atlas survey placeholders with full-effects flyover captures | All 12 placeholders replaced with [real desktop Godot flyovers](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/30367e80baa024fdae2618f4854f9f2cbcf4a48a) shot at 1440×810, with fog, weather, and characters kept on. Final atlas and Honey Bog reveal screenshots delivered; branch only, no APK. [Regenerate the shots](ATLAS_SCREENSHOTS.md). |
| ATLAS-03 | P1 · Review / verify | Clarify chart trails and show the full actual mountain | [World/Atlas toggle](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/062f9d085984a45d61f96bd3cc55f6794d77eadc) uses a real 1600×900 look across the mountain with projected labels for visited sites. Schematic route ink stays in Atlas mode; discovery leaders no longer cross labels. Desktop pause-menu toggle and grounded-discovery tests passed; screenshots delivered. Branch only, no APK. |
| POLISH-01 | P2 · Later | Officer's snow cone | After the 10/10 map pass: pull out a cone, scoop clean snow, and eat it. |
| COP-01 | P2 · In progress | 2 Spoons Ice Cream, police station, and honey fuel stop | Dot: [station blockout and cart timing prototype](https://github.com/SillyCrap/SillyCrap-GrandAdventures/tree/dot/2-spoons-station-prototype/tools/prototypes/2_spoons); no live placement yet. Two distinct concepts: full lowland station and compact ridge outpost. Keep the two-second arrest gag and single Karlson poster at the full station. [Full design notes](#police-station-ice-cream--honey-fuel-stop--cop-01). |
| COP-02 | P1 · Open | Fix Officer Brock's walk animation | Player reports Brock does not walk right. Check his normal patrol gait at walking speed, starts, stops, turns, and slopes. Fix foot sliding, uneven stride, or clipping only after observing the cause. Verify the walk separately from boarding, the snowman wagon gag, and his cone idle. |
| CLUB-01 | P2 · Open | Add the Boots and Pants Club | Find a distinct stop along an empty valley route. Give every character a dance, including playable characters and NPCs. [Design notes](#boots-and-pants-club--club-01). |

## Location ratings · 10/10 target for every area

These are the latest **recorded concept-art grades**, not progress percentages, and not necessarily grades of the pinned APK. **Provisional** means scoped or isolated evidence; **carried forward / historical** means it needs a fresh check. **Not graded** means there is no defensible score yet, not 0/10. Normal gameplay views, route logic, local construction and signs of life all count. Use the [scoring rubric and review evidence](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/dot/post-preview23-fixes/docs/world-area-fidelity.md) to update this table after each pass.

| Location | Current / 10 | What keeps it from 10/10 |
| --- | --- | --- |
| Lantern Town main hub / commons | **6.9** · provisional | Fresh commons approach; vary the retaining walls and cliff without closing lanes. |
| Lantern Town playable lower street and lookout rail | Not graded | Walk the restored lower street and check the rail on the current revision. |
| Lantern Town south skyline | **7.4** · provisional, scenery | Break repeating roofs and parallel terraces; fit them into the rock. |
| West Pass | Not graded | Review both directions, foot clearance and scenic framing. |
| Ice Canyon | Not graded | Review ice, walkability and visible versus physical boundaries. |
| East Gorge / East Terraces | **7.8** · provisional | Break up rock bands and waterfall/bank edges from a walking camera. |
| Glacier Tarn, catchpool and overlook | **7.2** · provisional tarn/catchpool; overlook not graded separately | Walk around the lower basin and check how it reads from the overlook. |
| Jade Valley terraces and waterfront | **7.5** | Improve the approach from alley to courtyard, bed the steps into rock and recheck path blockers. |
| Medusa's Hollow / NPC retreat | Not graded | Review the playable retreat separately from the distant shrine. |
| Hidden Shrine / Medusa Shrine spur | **6.6** · provisional | Walkable landing, rock joins and the quieter moss/timber palette. |
| Cloud Dock | **8.1** · carried forward | Differentiate working berths and tie the meltwater channel into the cliff; keep boarding clear. |
| Summit Camp and ferry landing | Not graded | Confirm the post-ferry uphill walk and both return directions; MAP-01. |
| Watch Terrace | Not graded | Independent grade of the walk, rails, wind and vista. |
| Wind-Bell Fortress | **8.0** | Seat the west rampart in the rock; check Carl and the paths that link the house levels. |
| Lantern Pass | **7.8** | Fit the market to the slope and verify the inn interior and daily routines. |
| The Spires | Not graded | Check the bridge approaches and the vista from a live traversal. |
| Frostbite Monastery | **7.6** | Rock repetition and a fresh ridge-to-inner-hall walkthrough. |
| Alf's plateau farm | **8.0** | Rocky terraces, route and evidence of daily work on the plateau. |
| Jadeite Mine workface | **8.0** · provisional | Wider-hall light, angular honey edges and route clarity. |
| Jadeite Mine Great Hall / Exchange | Not graded separately | Test station transfers and clear progression; don't reuse the workface grade. |
| Honeyvein Lower Works | **7.4** · provisional | Seat crystals into the rock and verify actual cart and world-exit transitions. |
| Cliffworks rail and mountainside | **7.6** · provisional | Broader eroded shelves, station silhouette and live traversal; keep the foot lane for now. |
| Ash Adit | **7.2** · provisional | Fractured basalt and lived-in pockets; verify the cart-to-Gloom transitions. |
| [Old Survey Walk](#old-survey-walk--mine-01--mine-02) | Not graded · prototype | Fit both live entrances and test the cart-free route with actual players. |
| [Golden Honey Chasm and ring island](#golden-honey-chasm-and-ring-island--mine-01--slug-01--slug-02) | Not graded · prototype | Verify live room connections, optional ring route, atmosphere and encounter. |
| Honey Bog | **7.0** | Continue the stained wet banks and cave outflow; diagnose the loading report separately. |
| Bee Cave / Queen's chamber route | **8.0** | Verify the gray-layer fix on the applicable build; vary the skylight and tunnel walls. |
| Mount Gloom crater | **7.4** | Connect ash-cut rock into the ridge and check the rim in motion. |
| Mount Gloom Wharf | **7.0** · historical | Recheck lighting at the landing and make freight and passenger paths distinct. |
| Bear Peak landmark and switchback | **7.9** · carried forward | Check that cheek, shoulder and glacier read as one mountain from the approach. |
| Bear Summit ringside | **8.3** · carried forward | Keep the thick clouds; bed the ring apron and drifts into uneven rock. |
| Bear Cave gym | **8.0** · carried forward | Separate gym grade: add rock and lighting variation around the gear. |
| Bear Wharf | **7.6** · carried forward | Seat the footings in cliff rock and verify the arrival and both return routes. |
| Distant ordinary docks | **5.0** · historical, scenery | Differentiate piers and their cliff anchors; no boarding. |
| Eastern Vale vista / distant settlements and turtle | Not graded · scenery | Review depth, cloud scale and silhouette from normal lookout angles. |
| [Cat Burglar Pirate Docks](#cat-burglar-pirate-docks--dock-02--art-04) | Not graded · concept | Fit the hidden docks to the cloud-facing cliff. Scenic departures only. |
| [Carl's Quiet Terrace](#carls-quiet-terrace--art-04--art-05) | Not graded · concept | Find a sheltered bench with believable water and avoid a duplicate Carl. |
| [Casey's Tumbledown Tavern expansion](#caseys-tumbledown-tavern-expansion--art-04) | Not graded · concept | Confirm the overhang and continuous waterwheel source/outlet. |
| [Belton's Brassworks](#beltons-brassworks--art-04) | Not graded · concept | Fit the forge to a working freight route and preserve public access. |
| [Public Chasm Settlements](#public-chasm-settlements--art-04) | Not graded · concept | Fit inhabited ledges and verify both bridge approaches; not the hidden honey chamber. |
| [Grand Bee-latis](#grand-bee-latis--bee-01) | Not graded · concept | Postgame Bee Cave gate, dramatic cloud-city reveal and playable districts. |
| [Police station, ice cream & honey fuel stop](#police-station-ice-cream--honey-fuel-stop--cop-01) | Not graded · concept | Main station: dry Jade Valley → Honey Bog approach. Compact second outpost: Lantern Pass → Spires trail, placement still to scout. |
| [Boots and Pants Club](#boots-and-pants-club--club-01) | Not graded · concept | Scout a side pocket on an empty rocky valley connector. |

## Notes for new locations

These are build notes, not placement approvals. Check each proposed footprint in the assembled world before committing to it. Keep public paths, existing puzzles and ferry approaches usable. Update the matching rating row after an in-game review.

### Cat Burglar Pirate Docks · DOCK-02 / ART-04
- **Concept:** [Pirate hideout reference](https://drive.google.com/file/d/1HBJf0uDQnnskbajE5QmqpIPQPIl-fPgA/view?usp=drivesdk). Hide tiered timber decks on a cloud-facing cliff spur. Use cargo nets, cranes and pirate pennants to distinguish it from a passenger port.
- **Part I gameplay rule:** The dolphins are scenery only. No call, mount, board, transfer, or ferry-map stop. They should launch visibly and disappear into the clouds. Keep that flight path clear of the playable passenger circuit. A separate story departure with the pirate cats is deferred to [Part II](#part-ii--last-on-the-checklist), not a Part I ferry.
- **First check:** Find a sheltered approach with a view of the launch and a clean cloud exit. Exact placement is open.

### Carl's Quiet Terrace · ART-04 / ART-05
- **Concept:** [Quiet terrace reference](https://drive.google.com/file/d/1aHgwDoCyLVbYPCGhVNXY88_nJj4DdT8W/view?usp=drivesdk). Try a sheltered lower bench near Wind-Bell, with fenced green plots, a shallow stream and low bridges. It should feel quieter and greener than the exposed bell courtyard.
- **Gameplay rule:** This is the same Carl's retreat, not a second copy or a replacement for the flirting cow at Wind-Bell. Give the terrace gentle access from town.
- **First check:** Find a stable bench, a believable stream source and outlet, and an approach that doesn't cross a steep drop.

### Casey's Tumbledown Tavern expansion · ART-04
- **Concept:** [Tumbledown Tavern reference](https://drive.google.com/file/d/1az9yPckaHhDjIDGcawm_TC7P39qAuiYz/view?usp=drivesdk). Start from the existing tavern. Fit a rock overhang, a weathered waterwheel, and a lower river landing to terrain that supports them.
- **Gameplay rule:** Keep the tavern and its ordinary approach usable. The wheel needs a visible upstream feed, a channel past it and a downhill outlet. Don't add a wheel to a dry site just to match the illustration.
- **First check:** Trace the stream and check the ground approach and landing before committing the footprint.

### Belton's Brassworks · ART-04
- **Concept:** [Brassworks reference](https://drive.google.com/file/d/1fM9rJF7MbdFYqy6uyXi-KqVWqqSNmy6Q/view?usp=drivesdk). Expand or redress the existing freight-side ore apron, weighhouse and crane at Mount Gloom Wharf. The hoist, sorting yard and furnace should make it clear where the mine cargo goes.
- **Gameplay rule:** Preserve the dry Ash Adit approach, lava crossings and passenger gangway. Don't put a second factory across the gorge or route passengers through the freight yard.
- **First check:** Fit the furnace on the existing work side and check crane swing, walking lanes and dolphin clearance. The exact furnace footprint is open.

### Public Chasm Settlements · ART-04
- **Concept:** [Chasm Settlements reference](https://drive.google.com/file/d/1Pty1jWuOni1X3yBWJoqca1XFiTo9bG1D/view?usp=drivesdk). Fit hanging homes, timber connections and tiered ledges into an existing exposed public gorge. Put everyday activity in side spaces so the bridge is still a through route.
- **Gameplay rule:** This is a public crossing, not the secret Golden Honey Chasm. Keep both bridge ends visibly anchored into rock and clearly readable from the walk.
- **First check:** Find a crossing with rock anchors for both ends, distinct near and far silhouettes, and enough room for two players and their cameras.

### Old Survey Walk · MINE-01 / MINE-02
- **Prototype:** [Linked walkthrough](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/11ce255ebd65d73c048821f3ee53ca905e94a2b98c/tools/prototypes/cliffworks_linked_walkthrough.gd). This cart-free route should lead from the lower Cliffworks footway through the chasm toward Mount Gloom. The station pads in the prototype are stand-ins.
- **Placement:** Candidate hidden mouth beside the lower footway near `(-175.4, 159.0, -770.3)`, not beside the railhead drop; fit a short approach to the rock. Candidate Gloom side landing near `(-224, 172, -910)`; preserve the existing mine-return doorway.
- **Gate:** In the full map, walk both ways with actual characters and local co-op, check door and spawn clearance, and keep the exposed walking lane open until this alternate route passes.

### Golden Honey Chasm and ring island · MINE-01 / SLUG-01 / SLUG-02
- **Prototype:** [Chasm scene](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/7fe0fd6c4fdd912eda69aba90f82af8e50cbb699/tools/prototypes/cliffworks_golden_honey_chasm.gd) and [Super Slug encounter](https://github.com/SillyCrap/SillyCrap-GrandAdventures/tree/4c5bbb02698beb0f18cde4f0fe026923598e5685/tools/prototypes/golden_ring_slug). A huge golden honey basin, an optional small ring island, and a slow uphill exit toward Gloom. Use a guarded, scary crossing if it spans peaks. The eye tower stays fixed and sweeps a beam; no fight.
- **Gameplay rule:** The slug crawls only while a player is in the room. After an hour of occupied time, he reaches the ring. The last ten seconds cue an original instrumental anime-opening-style countdown, no vocals. Keep the soft music entrance, cave echoes, bright particle reveal and grounded flex. The reveal unlocks Super Slug once. Only the playable version flies and drinks honey milk; the cave version patrols and flexes on the ground.
- **Gate:** Walk the main route without collecting the ring. Verify the island detour, occupied-time pause and resume, save/reload, local co-op, one-time roster unlock and grounded NPC behavior in the full game.

### Grand Bee-latis · BEE-01

- **Concept:** [Holy Honey Cloud City](https://drive.google.com/file/d/1ODvaxCeQ7FxDadYnVKyWQMESoblnqf4D/view?usp=drivesdk) is the reference image; the in-game location is **Grand Bee-latis**. It is a large, explorable city in the clouds, ruled by queen bees. The Bee Cave should frame the first reveal: a timber-lined cave mouth and cliff overlook give way to lantern-hung bridges, honeycomb towers, a tall pagoda palace and honeyfalls between floating districts. Keep the skyline layered and the gold honey visually distinct from ordinary water.
- **Story continuity:** The honey seeping out of Bee Cave created Honey Bog. See the local bog mist before entering, follow a continuous downhill honey stream back to the fractured cave mouth, and echo the amber comb pockets and honeyfalls at Grand Bee-latis after the Queen unlocks the gate. Do not reveal the city or open its route early.
- **Unlock:** A visible, closed gate in the Bee Cave opens only after the true ending makes the Queen Bee happy. The existing [true-ending path](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/dot/post-preview23-fixes/scripts/story.gd) thanks the player after the bear is fed. In the existing [win handler](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/dot/post-preview23-fixes/scripts/main.gd), both the summit result and the true ending set `Game.won`; do **not** use that flag alone. Hook the true ending, persist its gate unlock, and give the victory screen a way to continue in the same world without replaying or resetting the run. No extra boss fight or new unlock requirement.
- **Walk-in sequence:** Return to the Queen Bee’s court, take a separate signed side passage through the opened gate, and emerge at the cliff lookout. The first playable footbridge should lead straight to the arrival district, with queen-led city life beyond it. Keep the normal Bee Cave mouth, Queen’s chamber, and Honey Bog outflow intact; leave a clear path back to the cave.
- **First build and checks:** Establish the doorway, overlook, walkable arrival district and distant skyline before detailing every island. Give the major honeyfalls believable catchments. Test sealed-before-win, ordinary summit result still sealed, true-ending gate opens, continue/reload keeps it open, return travel, and shared local co-op without moving a player who did not enter. Don't add a map reveal before the gate is unlocked. No grade until a real in-game pass.

### Police station, ice cream & honey fuel stop · COP-01

- **Concept / name:** **2 Spoons Ice Cream** is the full lowland stop. [Honey Gas Station concept art](https://drive.google.com/file/d/1zqIsCOj64F314m-Q0Co1g_vNHxBiznz1/view?usp=drivesdk). Keep the curved tiled roof with red/blue lamps, awning ice cream counter, brass-and-glass pumps, and separate patrol wagon. Police give their mules **honey milk** to refuel.
- **Placement update (prototype, not live):** Reject the first east-bank sketch because its screenshot put the station by existing houses. The west-bank alternate near `x=-162, z=-40` is a visual staging site only, not a placement approval: all 20 footprint rays found support, with no raised obstruction; the sampled trail center was about 5.5 m from the footprint. The wide screenshot still reads as part of the boardwalk settlement; do not treat it as the intended isolated roadside stop. Walk the side spur in both directions with actual characters before committing the location. The standalone wagon timing tests passed, but the payment trigger, player handoff, children and snow-cone idle are not wired into the game.
- **Supplied station mesh:** [Honey Gas Station source](https://drive.google.com/file/d/16v6xsts_4HsE-BFwz5GEP1cpp46KDOt7/view) replaced the procedural building in the Godot preview. The validated lighter copy has 115,604 triangles (raw OBJ: 5,907,580 faces) and a 2K color texture. Preserve the giant lit 2 Spoons print, one torn rear Karlson notice, closed snow-patrol gag, and pedestrian route. Still a preview; do not mark live or ship an APK.
- **Original site (rejected after visual check):** Dry-bank path from Jade Valley’s west riverfront to the first Honey Bog boardwalk, on a small side pullout **before** the timber crossing. Start the layout check around `x=-146, z=-41`. Desktop survey found terrain support and no collision above it at all 25 sample points across an 8 × 6 m candidate footprint; about 1.74 m of grade change means stepped stone footings, not a flattened hillside. Set the pumps and wagon off the through path, leave turn/queue space, and keep a discreet walk behind the building for the poster. Preserve the riverbank, the existing dry approach, the boardwalk, and the current Honey Patrol route until the station and wagon fit are tested.
- **Placement rule for subsequent stations:** Space them along the giant, sparsely populated rock valleys, away from houses, docks, and boardwalk hubs. The owner approves flattening a localized station pad where needed. Blend the apron into the existing slope, keep the through trail and sightlines clear, and leave the surrounding rock slopes and ravines intact. Check an approach-wide view before placing a station, not just a close-up.
- **Second site · small snowy valley town (scout first):** Use a long, empty rock valley on the Lantern Pass → Spires climb, not an existing settlement. Borrow the short, slightly crooked main street, narrow frontage, porch lights, and stoops of an older East Coast American town; use Chinese-style curved tile roofs, exposed timber, lattice windows, and stone foundations. Fit a few staggered houses, the distinct fuel/patrol stop, and a side snow yard onto small stepped pads. Keep the through trail and mule turn clear; no second 2 Spoons storefront or duplicate arrest sequence. Put one incongruously official pedestrian-crossing sign in the middle of the main street with no crosswalk, intersection, trigger, or crossing logic.
- **Astra handoff:** [Snowy-town review branch](https://github.com/SillyCrap/SillyCrap-GrandAdventures/tree/dot/2-spoons-station-prototype/tools/prototypes/snowy_outpost). Latest terrain-fit pass moved the end house inward, replaced floating blocks with fitted stone piers and short ground-seated stoops, and tapered the curving street into the slope. Keep the no-crosswalk sign. Scoped Godot study sampled 25 support points without a center gap; walk and check final collision before live placement.
- **Trigger and sequence (main station only):** When a player **pays for honey**, the cop takes it as a bribe, arrests that player, and throws them onto the cart. Play a quick *SpongeBob* wink about stealing a balloon on Balloon Day, using original in-game dialogue. The cop keeps the player on the cart for **two seconds**, says **“Time’s up!”**, then releases them and returns control.
- **Snow activity (snowy outpost only):** Move the rat kids, snowman, and repeating wagon gag to a genuinely snowy stop. The patrol wagon rolls over the snowman in its side yard, stops for honey, and comes back once the kids rebuild it. Keep the kids and the through trail clear of the wagon. The lowland 2 Spoons bog-side preview instead keeps its sign, counter, honey pumps, Officer Brock, and the original Honey Patrol wagon and draft animal. The separate cold-weather cone-scoop idle belongs where snow can occur naturally. Let players push a snowball through powder to grow it and roll it back to the kids’ snowman; keep it out of the through lane and give the group one shared rebuild, not one per player. The isolated Godot snow-yard fixture verified two mock character bodies pushing one growing snowball, visible marks in the powder, and exactly one shared rebuild event. Live town integration remains open.
- **Hidden Easter egg:** Hang exactly one wanted poster on the **back of the building** reading **“Where is Karlson”**, a nod to Milkman Karlson.
- **Acceptance:** Test the honey-payment trigger, the gag and two-second release, and that other players keep control. Verify exactly one poster, on the back wall. Site remains unbuilt and ungraded.

### Boots and Pants Club · CLUB-01

- **Placement:** Scout a side pocket along a long, empty rocky valley route. Give the club its own landmark and leave the through trail clear. Exact location is open; this is not a live map pin.
- **The hook:** Every character can dance here. Give each character at least one recognizable move or silhouette; mix solo moves and shared beats so it feels like a dance floor, not one animation copied across the cast.
- **Acceptance:** Check the full cast, including playable characters and NPCs. Joined players can independently start and stop dancing without disrupting the other players or freezing the room. Keep progression NPCs in their normal roles outside the club.

## Check before branching or shipping

- [PR #71: mountain towns and Jade waterfront](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/71), [#70: Wind-Bell Fortress](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/70), [#69: east peaks and routes](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/69), and [#67: terrain and foliage culling](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/67) are separate tracks. Check their current head and base before touching the same files.
- The pinned playtest reference for these reports is **Preview 23**. Do not treat follow-up prototype fixes as included in that APK. No build, tag, or gameplay merge was made to create this checklist.
- Record a new report as: **ID · priority · status · title · location/build · acceptance check · worker/branch · evidence/next step**. Link larger notes or tests rather than pasting chat transcripts.

## Completed work

| ID | Verified result | Commit/build and test evidence |
| --- | --- | --- |
| — | Move future verified fixes here; leave prototype and review rows open above. | — |

## Part II · Last on the checklist

### PART2-01 · The Way of the Goat

**Deferred. Start only after Part I is finished.** After the player wins Part I, the Cat Burglar Pirate Docks become the departure point for a new adventure with the pirate cats. Stiffles and a cat companion set sail for the cloud cities. Larry stays behind; the travelling duo for Part II is Stiffles and the cat.

- Keep the departure locked throughout Part I and separate from the ordinary dolphin ferry network. Existing scenic dolphin flights remain unboardable.
- Keep this separate from the Grand Bee-latis cave gate. The city unlock and the Part II departure are distinct postgame beats.
- Before calling it done, verify that the departure is locked before the Part I story win, opens after it, and that the new adventure starts with Stiffles and the cat, not Larry.

