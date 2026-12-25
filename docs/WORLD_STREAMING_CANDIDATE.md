# Real mountain streaming — candidate handoff (2026-12-24)

**Status:** Architecture and executable scheduling reference only. No production entry point or shipped world behavior has changed. Do not enable streaming until the native acceptance gates below pass.

Owner intent: begin in Stiffles/Larry's hut with walkable ground, stream actual world pieces while playing, retain original geometry/collision and quality, do not build the world twice. Use title/intro time for one-time work.

## Measured baseline and source

Main._ready currently builds all MountainLevel, joins the complete subtree, runs AFTER_BUILD, and constructs NPCs, quests, checkpoints, power-ups, cameras, menus and LAN. WORLD_BUDGET.tidy merges/culls drawing; FarRest pauses processing and explicitly keeps everything loaded and solid. Neither is actual streaming.

Prior experimental staged-title native run (not rerun for this handoff): responsive title at 6.649 s, detached build 99.140 s, synchronous registration 15.388 s. Base 1.820 s; terrain 8.109 s; lower world/farm/ridge/valley 57.467 s; high mountain 12.564 s; mansion/docks/mine 1.225 s; gloom/ferries 8.055 s; final details 7.722 s; world budget 2.177 s. Prior full headless baseline around 133 s. Detached global-transform warnings still require correction. Current main Terrain has startup-cache hooks. Earlier 5.56 s cold to 17 ms hit was a heightfield-only fixture, not full-world load. The largest measured opportunity is lower world assembly, not hiding another loading screen.

## Reuse the existing real cells

- scripts/land/baked_land.gd stores ground data (h, lies, maps, order), cell pairs [near mesh, plain mesh], and strewn transform batches. Its of() iterates z/x coordinates at SKIN.CELL=24 **samples**, omitting empty cells. Array index is NOT a grid coordinate. New bake manifest must serialize stable grid coordinates and both actual world-space mesh AABBs, including overhangs. Existing bakes can use paired AABBs and stable content fingerprints for initial parity checks; do not infer a grid index from compacted array.
- scripts/land/skin.gd.show() creates two MeshInstances plus a ConcavePolygonShape3D using exact near mesh faces. This is a genuine physical cell: construct only requested cells, preserving pair, material, LOD thresholds, exact faces/collision and land group. Identity/world coordinates; include crossing AABBs. Not render-only hiding or rerolling geometry.
- scripts/land/dress.gd.sow() emits 48 m spatial scatter batches; dress() now creates all props, MultiMeshes, Things colliders and Lawn. Persist cell/batch IDs and extract pre-baked batches without rerolling variants. Split Things registration by chunk, retain one compatible Lawn owner, or test lawn deduplication. Passing an empty dictionary to dress triggers sow of the whole land: skip dress for genuinely empty selected batches.
- LowerSlopes and MountainRock currently load whole .res bakes. Subset instantiation reduces assembly/registration but **not** resource decode/memory until bakes are physically split. Stage 2 splits region resources by manifest and retains lightweight height queries and shared assets. Preserve checksums and quality.
- mountain_rock.gd.put_up mutates bake (ours, press Bee-lantis, bowl.trees), computes high.fine/heights, adds mine rock, bowl, hollow cloud and land_cover. Prepare exactly once per world generation, freeze/bake final result; never call put_up/press per cell. BakedLand.ours filters scatter and press rewrites heights/meshes/scatter. Set-in metadata/seams must exist before cell visibility.
- Terrain.build still creates shared legacy heightmap, portal/set-in holes, fringe and LowerSlopes. Preserve small shared metadata/collision fallback first, then partition legacy physical surfaces with overlap samples, exact NAN holes, ledges/fringe. Never fill a missing set-in provider with fake ground. Both providers ready at seams.
- Keep far skyline/parallax and cheap distant silhouettes resident, no texture downscale or low-detail replacements for real near terrain.

## Candidate region ownership and dependencies

Not audited polygons: divide actual authored paths and scenery into precise bounded groups, never cut through bridges/caves/arrival pads. Travel edges reserve both endpoints and connecting corridor. Conservative XZ bounds initially include potentially vertically overlapping providers; layered identity later.

| Group | Mandatory build/metadata ownership |
|---|---|
| Shared base | MountainLevel materials, Passage/Crag, floors, old height cache and set-in callbacks; global world bounds/sky/weather, lightweight atlas and authored route metadata. town_ext, Ridge.lay_ridge and _walkways contribute floor metadata before Terrain. Split planning from actual nodes. |
| Stump and outward corridor | StumpHome.WOOD, adjacent lower/Bog land, route, world edge gap/lid, original bunk transforms and yard fire/checkpoint pads. StumpHome.install currently near end; WOOD._old depends on terrain.set_in and height_at, requiring metadata first. Fresh spawn must be real hut, not MountainLevel.START (Lantern Town). |
| Bog/Jade/Lantern lower routes | Valley.build, _town, town_ext, farm, river, Jui, hollow, goat shrine, two_spoons, bridge and approach. Split by authored route, especially cave mouth. Boot hut plus outward cells, schedule first town. |
| Ridge/Cloud Dock/Summit Camp | Ridge, bridge, Sky Harbour wall gate, boarding endpoints, checkpoints/ferry and shoulders. |
| High mountain | HighMountain metadata and baked cells, ClimbTowns, Alf farm/weed, Wind-Bell Fortress, snow city, high lake, outpost, coliseum. Terrain seam, PADS/TRAIL/bridge dependencies. |
| Mansion/docks/mine | Scary mansion, pirate docks, Boots & Pants, JadeMine, route landmarks, mine layers, both endpoint reservations. |
| Gloom/Bear/honey route | MountGloom, GoldenHoneyRoute, BearWharf, passenger network, summit/Bear ending, Bee-lantis bowl. Global save/quest/boss metadata independent of instantiation. |
| Details | _trees/_details/_pockets/markets, CameraWalls, world water contact, far lamps, snow FX, WORLD_BUDGET. Extract by region; keep cross-region query metadata global. |

## Runtime contract

1. Display title/movie immediately; prepare lightweight metadata once. Preflight save header/checkpoint destinations without mutating saves/live nodes. Fresh game reserves true hut/bunks/yard, five spawn pads and a walkable corridor. Continue reserves every saved seat's valid destination. Never move player to different city because that chunk isn't ready. Character select must not recreate mountain.
2. Manifest: content generation/fingerprint, stable ID, true bounds, dependency IDs, logical owner, render/collision residency, authored ingress/egress and standable route probes. Missing/cyclic dependencies or fingerprint mismatch opt out before partial game starts. Keep precise authored terrain collision.
3. Scheduler union of authoritative host local/P2–P5/LAN remote seats, real velocities and cameras, respawn/continue destinations, NPC/story/quest and transport pins. Guests cannot set arbitrary authoritative coordinates. Bubble/alternate dimension/airborne movement reserve mountain return points. Anticipate all authored outgoing branches plus sampled velocity corridor. Lead distance based on measured p95 build+attach time and maximum character/vehicle speed; reference 64 m/4 s is test policy, not measured production calibration.
4. Start one detached worker (global caches not proven thread-safe for concurrent construction). Worker creates selected subtree + scoped callback list, no active-tree operations. MISSING → BUILDING → BUILT → ATTACHED → READY. Main thread joins bounded work, runs that chunk's callbacks, registers groups and actors, waits physics frames and certifies route/standable collision before exposing ingress. Never treat thread completion as ready. Failed chunk blocks arrival and shows safe entry cue, not teleport/fall through. Explicit opt-in only; fallback full assembly before starting, never a second full build in an active game.
5. after_build.gd currently uses single static queue; replace with per-job callback lists/dependency barriers. Never flush unrelated partial jobs. Detached transform warnings require repair. Things/Mats/Tread/skin shared caches and mutable baked resources need one owner. WORLD_BUDGET.tidy per detached chunk, matching visibility policies and preserving held references; no cross-boundary merges.
6. Stage 1 monotonic **load-once** residency. No eviction, NPC or encounter reset, duplicate work. Saves time until initial play; eventual memory may still reach full-world size. After parity, implement hysteresis and bounded eviction only for proven disposable cells. Never remove a chunk under a pet/remote player/camera/vehicle, active story/NPC route, reserved checkpoint or transport.

## Stateful integration conditions before default enable

- Main._ready eagerly dereferences level.shrine/valley/campfires/jui/flock/summit/ice/mine and ferry endpoints. Split global authority from per-region registration; staged-title must not simultaneously run full MountainLevel.build.
- SaveGame.load_into currently scans live groups for cooldowns/gold and restores slug ring, story/side jobs and ice by node. Absent nodes would lose state. Centralize stable IDs; hydrate collected/cooldown/quest data on attach. Save authoritative IDs and state, not just resident nodes.
- UpperRouteCheckpoints.install waits two physics frames for assembled floors before probing. Convert to idempotent per-ready-region certification with existing stable aliases and five distinct pads. Continue/respawn explicitly reserves intended pads. No fallback to Lantern Town for fresh hut.
- Folk._ready eagerly builds everyone; quests depend on giver objects; Story.build spawns pieces and honey lookup. Classify global/pinned/region-local actor IDs; register once. FarRest.gather clears props, and _carry_on uses ground raycasts; incremental region registration, no actor teleport onto missing ground. Native NPC route crossing pins. Preserve stable NPC IDs for LAN snapshots, not residency order. Snow encounter clear timers count actual town visits, not chunk attach.
- ExplorationMap.register_landmarks and story/quest/narrator daughter/son/Tarot use authored metadata, not require node residency for map entries. Preserve P1-only cutscene controls. Camera interest doesn't certify walkability.
- PassengerDolphinNetwork.activate, ferries, mine carts, bubble/practice/boss arenas reserve origin and full path/destination before movement. Keep origins until arrival, verify standable landings; bridge collision atomic across visual cells.
- Per-region registration rather than frame-wide scans; live graphics/asset physics/snowprint settings retained.

## Native gates (NOT RUN in this pass)

- Actual BakedLand cell comparison: construct limited selection through unchanged SKIN.show. Compare exact key, mesh arrays/material/near-far LOD and collision faces against original full build. Verify no unrequested cells exist. Include omitted empty cells, hole/overhang/border; PhysicsServer raycasts after attach on exact shared seams. Test pre-baked scatter counts/transforms and collide/interact parity.
- Deterministic registration IDs regardless of order; no duplicate Game/Passage/Story/Folk records, orphan nodes or detached-transform errors. Log cold/warm resident counts, exact construction and attach durations/memory, first title input, first playable hut, incremental p95/max frame gaps, eventual full traversal. Measure benefit, not only loading overlay.
- Real new 1–5 local players spawn in separate hut pads; independent far saved checkpoint continues; both heroes walk out and to next town then return; max sprint, abrupt turn, stand beside seam, no jump/teleport/respawn required. Distant remote/local seats plus real LAN reconnect; correct independent cameras and union.
- Intro/menu usable while hut and route assemble, never build title+adventure twice. Cold Android/handheld, Compatibility and Forward+ Windows. Compare approved visuals, no lowered asset quality.
- Verify all cross-route NPC behavior, quests/collectibles/wallets, ice, daughter/son, snow-clear travel semantics, bridge/cave/mine/cart/ferry/Bear, checkpoints/save reload at far towns, opening cutscenes. Only then enable candidate; no release.

## Executable scope

Run python3 tools/streaming/scheduler_reference.py. Pure deterministic reference contract; not Godot adapter. Ten synthetic tests pass: no far startup work, one worker/no partial readiness; velocity sweep; multi-seat union; reserved destinations/camera; overlap/outside rejection; failure blocks dependency; queue cancellation; invalid graphs/states/seats. This is not engine integration/actual geometry, network, wall-clock load or rendering proof. It describes expected behavior for native adapter.

Restored cloud was cold/read-only, prior local staged checkout/logs absent. Source inspected on main via GitHub; Python tests executed without writing files. No production source touched and no new full-world launch.
