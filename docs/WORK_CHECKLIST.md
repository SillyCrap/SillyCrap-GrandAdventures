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

## Start here: traversal and regressions

| ID | Priority / status | Work | Acceptance / handoff |
| --- | --- | --- | --- |
| MAP-01 | P0 · Review / verify | Invisible wall and return lip on the first dolphin route | Reproduced the return stall in Preview 23's assembled game on desktop Godot. On [the follow-up fix](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/67224d7d739bda5bb54d185ddaa8882c2bbcd73c), Stiffles and Larry rode Cloud Dock → Summit Camp in local split-screen and each walked the lip out and back without jumping. Existing flank barriers held in the terrain fixture. Not merged or retested on Android. |
| MAP-02 | P0 · In progress | Honey Bog sometimes appears as missing terrain or floating props on Android | Preview 23's assembled world passed 108 floor probes and an actual Stiffles walk from the Jade-side approach to Bee Cave in desktop headless Godot with mobile-budget logic enabled. No collision gap on that route. Android rendering/memory and the cave-to-Bog direction remain unverified. [Repeatable route probe](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/35ee93fd90a8dcfb2f7e1ff914ccfc183578c369/tools/prototypes/preview23_live_route_probe.gd). |
| MAP-03 | P0 · Review / verify | Bee Cave gray layers and entrance clipping | The gray layer was reproduced in Compatibility; recheck the full entrance through the Queen's chamber and back with both characters. Distinguish a visual obstruction from a collider. See [PR #71](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/71). |
| MAP-04 | P1 · Open | Steps, snow patches, hovering trees and missing railing collision | Start with the switchback stairs and Jade Valley. Walk without jumping through intended paths, keep solid railings from being pass-through, and don't introduce new invisible barriers. Audit other walkways after the named spots. |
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
| ART-01 | P1 · In progress | Mountain silhouette and rock depth | Dot / `dot/post-preview23-fixes`: Cliffworks footings verified in a fixture. Continue eroded rock shelves and overhangs across Cliffworks, Bear and Gloom. Treat silhouettes, seams and non-repeating rock from the walking camera, not just with normal maps. Keep thicker Bear Summit clouds. |
| ART-02 | P1 · In progress | Regrade every area toward the concept art | Dot / [area scorecard](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/dot/post-preview23-fixes/docs/world-area-fidelity.md). Recheck playable Lantern Town separately from skyline, Medusa retreat separately from shrine, and every unreviewed connector. Record honest area scores and evidence. |
| ART-03 | P1 · Open | Water, honey and snow continuity | Trace visible sources and outlets, breakup/foam and splash at rocks, correctly paced honey, convincing snow coverage and buildup against buildings/rocks, and natural edges on all walkways. Verify movement and camera clearance, not only stills. |
| ART-04 | P2 · Open | Fill empty connector passages and fit new concepts to terrain | Start with mines and mountain trails. Use quiet spaces and intentional side pockets. Fit Carl's terrace, Casey's waterwheel tavern, Belton's Brassworks, the public chasm crossing and the scenic pirate docks to existing slopes/water/routes; don't duplicate NPCs or block through routes. |
| ART-05 | P2 · Review / verify | Wind-Bell cast and settlement identity | Check actual Carl (flirting cow) is at Wind-Bell, not a mule or duplicate. Verify Baozi's replacement vendor slot and no missing service. Preserve mixed hub and distinct animal settlements. |
| PERF-01 | P1 · Review / verify | Render distance, terrain chunking and frame pacing | Review [PR #67](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/67). Compare the same route and camera on PC and Android; measure frame times, submitted geometry and memory. Don't use screenshots or software rendering as proof of a device fix. User asked not to prioritize tuning their specific phone over work on the world. |
| POLISH-01 | P2 · Later | Officer's snow cone | After the 10/10 map pass: pull out a cone, scoop clean snow, and eat it. |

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
| Old Survey Walk | Not graded · prototype | Fit both live entrances and test the cart-free route with actual players. |
| Golden Honey Chasm and ring island | Not graded · prototype | Verify live room connections, optional ring route, atmosphere and encounter. |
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
| Cat Burglar Pirate Docks | Not graded · concept | Fit the hidden docks to the cloud-facing cliff. Scenic departures only. |
| Carl's Quiet Terrace | Not graded · concept | Find a sheltered bench with believable water and avoid a duplicate Carl. |
| Casey's Tumbledown Tavern expansion | Not graded · concept | Confirm the overhang and continuous waterwheel source/outlet. |
| Belton's Brassworks | Not graded · concept | Fit the forge to a working freight route and preserve public access. |
| Public Chasm Settlements | Not graded · concept | Fit inhabited ledges and verify both bridge approaches; not the hidden honey chamber. |

## Check before branching or shipping

- [PR #71: mountain towns and Jade waterfront](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/71), [#70: Wind-Bell Fortress](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/70), [#69: east peaks and routes](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/69), and [#67: terrain and foliage culling](https://github.com/SillyCrap/SillyCrap-GrandAdventures/pull/67) are separate tracks. Check their current head and base before touching the same files.
- The pinned playtest reference for these reports is **Preview 23**. Do not treat follow-up prototype fixes as included in that APK. No build, tag, or gameplay merge was made to create this checklist.
- Record a new report as: **ID · priority · status · title · location/build · acceptance check · worker/branch · evidence/next step**. Link larger notes or tests rather than pasting chat transcripts.

## Completed work

| ID | Verified result | Commit/build and test evidence |
| --- | --- | --- |
| — | Move future verified fixes here; leave prototype and review rows open above. | — |
