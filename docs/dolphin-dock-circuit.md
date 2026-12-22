# Passenger dolphin circuit — post-v0.4.1

Owner direction, December 21, 2026: four enhanced, geographically spread-out passenger docks, linked in a circle. Every ride ends at a physical dock. Expand/move terrain or ports where needed. Pirate-cat docks are a separate, walkable harbor, with scenic freight dolphins and one reserved Part II berth beside a flying pirate ship; its cat says “Another time Meowtee” and prevents premature departure.

## Current shipped baseline (v0.4.1)

- Cloud Dock: ridge ferry departure saddle at (58, 32.15, -79); actual dock and access. First service goes to Summit Camp saddle (2, Summit y+17, -172), but the landing (4, Summit y, -171) is land, not a destination dock.
- Mount Gloom–Bear: independent shuttle from Mount Gloom Wharf to Bear Wharf saddle (-49.5, 192.82, -952.05), landing (-47.8, 192.67, -945.8). Gloom and Bear are regionally close; survey farther separated terrain/connectors rather than adding another nearby pier.
- Exploration map only advertises Cloud → Summit and Gloom → Bear legs. No connected four-stop route exists.
- Pirate-cat quay has a live approach at (176, 43.7, -336), scenic freight dolphin and guards. No player ferry; no ship/departure activation yet.

## Work order / acceptance

1. Map four candidate real passenger-port regions against existing terrain, progression and travel distances. Keep Cloud Dock's visited access, survey a useful middle-world replacement or expansion for the Summit landing, and distinct western volcanic and upper mountain stop approaches. User grants terrain/path relocation; do not choose a cliff solely from an aerial screenshot. Draw the full four-stop route on the actual world overview, then fit each stop.
2. Make four physical landings, individual berths and meaningful architecture. Ground support, two-way foot access, departure/arrival signs and pathfinding; every unload point is safely on a walkable dock. Keep early and final story progression intact (don't introduce a route that jumps required gates).
3. Connect the four stops as a circle (bidirectional rides/return where appropriate). No teleport, and no scenic dolphin registration. Every travel action has actual takeoff, flight, descent and boarding/unloading; fit spline and clearance to terrain, wings and cameras. Real two- and five-player ride tests, all legs, whole loop, leave/rejoin and relevant save/online behavior. Map arrows and labels reflect actual ports and destinations.
4. Upgrade each port with local cargo, lanterns, ropes, bell, railings and distinct architecture. Expand walkable pirate harbor with an actual flying pirate ship at the reserved berth, non-boarding cat dialogue “Another time Meowtee”; Part II remains locked in Part I. Keep the independent scenic freight flight.
5. Share actual Godot overview and ride views at meaningful milestones. No new release until owner asks. This planning document does not imply any new route or dock is shipped.
