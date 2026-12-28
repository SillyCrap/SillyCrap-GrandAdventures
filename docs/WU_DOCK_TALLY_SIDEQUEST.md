# Wu's lunch cover

A repeatable, optional Cloud Dock job worth two gold. Dockmaster Wu asks a player to cover the real Porter Min's existing cargo run. It follows ordinary random offers and the accepted-only ten-minute active gameplay timer. It requires no new NPC, prop, geometry, spawn location, movement override, or reward from the crane.

- Accept with the real Wu at Cloud Dock.
- Use the ordinary interact action beside Min at the lower-wharf pickup stop.
- Walk with his original loaded cargo route across the lower wharf; standing still, running backwards, an upper deck, or an unladen porter do not count.
- Interact beside him when he actually stops at unloading.
- Return to Wu for exactly two gold. The original parcel stays his own prop. There is no reward until the turn-in and no repeated payout for the same accepted job.

This requires the resident Cloud Dock, authentic named folk, and the native Lower wharf collision support and clearance. The helper refuses unavailable/blocked routes rather than inventing a fallback marker or teleporting a player. Existing per-seat carrier authority, repeatable schedule, quest save state and optional purchased-map compass govern the interaction.

Source: f57e82f0b63583f691ab62f80d7aa3f686c3a2c7, using the authored DockFolk route. Native Godot scoped regression passed 56/56 checks using the actual helper, schedule, save/authority and dock route source with test-only moving bodies and collision floors. This covered correct stop, parcel and forward movement, lower-vs-upper floor, owner and remote authority, persistence, one reward, replay and expiry. This is not an actual ENet run or verification of production dock geometry. The actual-Main harness is included for the full checkout and remains unrun; its GDScript parser check passed. No release or platform certification is implied.
