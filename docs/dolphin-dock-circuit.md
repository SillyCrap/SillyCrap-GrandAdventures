# Passenger dolphin circuit — four distinct regions
Owner direction, December 21, 2026: four geographically spread-out passenger
docks, joined in a circle, with giant dolphins and substantial, distinct
regional harbors. Every passenger ride ends at a physical accessible port.
The pirate-cat harbor is a separate explorable Part II teaser, not a
fifth passenger stop. No new release is requested.

## Four-stop service
Clockwise: **Cloud Island Harbor → West Switchback / Golden Honeyfalls →
Mount Gloom / Jadeite Sky Exchange → Bear East Expedition Harbor → Cloud**.
Two passenger dolphins begin at opposite docks and cycle empty or with up to
five local riders. Legs use authored rise/offset/lead curves rather than
teleportation; time follows the actual 3D distance. Each physical saddle and
landing has its own yaw, and Cloud transfers follow its real vertical motion.

| Stop | Saddle center (x, y, z) | Landing |
|---|---|---|
| Cloud Island | (297, 37.31, -108.4) + moving offset | (297, 37.31, -102.4) + offset |
| West Switchback | (-204, 84, -500) | (-198, 84, -500) |
| Gloom Sky Exchange | (-157, 225, -911.45) | (-157, 225, -905.45) |
| Bear East | (65, 205, -972) | (65, 205, -966) |

The first discovery of Mount Gloom or its wharf is still required before
West-to-Gloom boarding, preserving the Jadeite Mine story approach. The
service can reposition empty when the gate is closed. Summit Camp remains
walkable, not a false dock; old western Bear berth remains a scenic trestle.
Map labels and next-dock arrows correspond to the actual ordered service.
The four-port architecture is intentionally not four copies of a pier.

## Regional design
- **Cloud Island:** Two much larger hovering islands, approximately 64 × 55
  and 78 × 62 m, with snowy cedar/jade pavilions, pine gardens, long bridges,
  service berths and freight dolphins. Both islands gently rise and fall
  4.4 m peak to peak on a 24-second period. Physical decks, travelers, and
  active saddle move together. The first bridge pivots at the original
  mainland dock, with a narrow guarded passage through only the obsolete
  east world-boundary strip; the rest of the perimeter is unchanged.
- **West Switchback:** Timber and Chinese-style golden honeyworks occupy
  an underused western mountain shoulder. The additional 22 × 28 m cargo
  terrace has a visible, downhill 31 m golden cascade into a rock-seated
  cistern. Native winding footpaths connect to the original mountain road.
- **Gloom:** Lightning-powered ore loading terrace, animated hoist, local
  jade collector, 52.57 m moving passenger lift, and high curved basalt
  passenger quay with offset flagstone joints, jadeite inlays, stone rails,
  lanterns and stepped load-bearing stone piers. A further 27 × 20 m
  Jadeite Sky Exchange offers an inland stone plaza, jadeite display,
  curved two-tier pavilion and physically separated scenery-only freight
  dolphin, not another passenger trigger. The climb to its passenger dock
  remains a real lift, followed by the protected skywalk.
- **Bear East:** Snowy stone expedition harbor beyond the hidden-home ridge,
  broad common concourse, independent supply plazas and distinct freight
  piers approximately 96 m apart. Regraded rounded native approaches and
  shared recessed meeting plaza avoid competing terrain/deck floors, retain
  the hidden home's screening, and lead to a flush ferry apron. It is an
  expedition destination, not another copy of the mine port.

## Local/native validation
- Native ferry controller fixture: 35 checks, zero failures (physical five-player
  transfer, travel duration, separate arrivals, rejoin and leave mid-flight,
  closed progression gate, passenger knock/ragdoll protection, and legacy two-stop behavior).
- Two production services: 600 seconds of the actual timing and moving dock;
  minimum center spacing 491.66 m, and minimum distance to the Gloom scenic
  freight center 67.72 m, versus conservative 38 m hull separation.
- Actual world animated flight outline: 466,872 sampled hull points, zero
  collision ray hits at neutral and Cloud's highest/lowest positions;
  minimum terrain clearance 7.16 m. This is in-engine sampling, not physical
  Steam Deck / Windows performance validation.
- Cloud scope: 4.4 m vertical excursion, 355/355 grounded physical passenger
  frames, <1 mm maximum deck-relative error and zero saddle error;
  391 deck rays, 270 half-meter player probes, 205 terrain crossing samples,
  960 boundary-protection terrain rays and 1.24 million scoped flight points.
  Actual Main: 170 player waypoint arrivals; both heroes independently walked
  mainland → both moving islands → active landing → mainland, no jumps.
- Gloom scoped ore terrace: 132 floor rays and nine seated piers; lift P1/P2
  physical round trip worst deck-relative error 0.133 m. Exchange: 130
  floor rays, 24 real Pet walk waypoints (both heroes), no failures; static
  freight outline 147 points, no dock collision and minimum land clearance
  20.37 m. Actual Main validated both lift directions and the upper boarding
  quay, addressed the redundant low-side rail, then separately walked both
  heroes through the new Sky Exchange and all the way back to the mine road.
  Maximum actual lift relative-height errors 0.131 m up and 0.133 m down.
- Bear scope: 27 paired grounded walk waypoints; 168 deck rays, 666 terrain
  samples, 52 supports, zero terrain intrusion. Actual Main: both heroes
  accessed the grounded passenger apron and returned to the preexisting
  mountain road without jumping; sightline to the hidden home screened.
- Actual Main atlas test passes grounded new-stop discovery, route labels,
  independent local views, and normal atlas browsing. The selected legacy
  suite ferry regression passes the new physical West arrival.
- Real Main return-flight failure was traced to independent ragdoll bones
  falling below the moving island while the seated player transform remained
  attached to the ferry. Accepted riders discard stale ragdolls and ordinary
  scenery attacks cannot detach them in flight; a genuine faint/leave still
  releases the seat. Actual Bear-to-Cloud arrival verified both separate
  players standing on the moving deck at all four bob phases, separately
  tested in the actual game at neutral, highest, descending neutral and
  lowest positions. Full actual Main with two controlled heroes completed every physical boarding, all four occupied flights, both West/Bear road walks in both directions, and four distinct grounded arrivals: 57 checks, zero failures.

QA scripts: tests/dolphin_circuit_qa.gd, tests/dolphin_service_spacing_qa.gd,
tests/dolphin_scene_clearance_qa.gd, tests/passenger_dolphin_network_qa.gd,
tests/cloud_island_access_qa.gd, tests/cloud_island_motion_qa.gd,
tests/cloud_arrival_ferry_qa.gd, tests/cloud_dismount_scope_qa.gd,
tests/gloom_full_access_qa.gd, tests/gloom_exchange_qa.gd,
tests/circuit_dock_access_qa.gd, and the port-specific scoped fixtures.

## Separate pirate docks
Original walkable pirate quay and freight flight stay non-boardable.
The reserved flying-ship berth is explorable; its cat says exactly
“Another time Meowtee”. The departure remains locked for Part II. See
[pirate-cat-docks.md](pirate-cat-docks.md).
