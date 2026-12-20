# Jadeite Mine front incline

From the outdoor Jadeite Mine approach past the monastery, continue through the main timber mouth. The old gate snapped the rider to the underworld mine scene during a black fade. It now boards the Jadeite Incline and carries the character from the tail of the outdoor tunnel to the entrance of the Exchange shaft. The **Incline to Surface** sign at the back of that shaft is the return trip.

The route is roughly 840 m in world coordinates, takes about 12 seconds, and moves the character along a continuous curved path every physics tick. The covered cab gets its own rider-only camera until arrival. It does not modify the existing walkable mine, the exchange carts, the Gloom rock-arch clearance, or another player's camera. Riders can't steer, switch characters, or collide mid-trip. The game restores their gameplay camera and normal collision at the destination.

The Ash Adit–Mount Gloom pair and the Cliffworks portals still use the prior doorway handoff. The five working ore shuttles were already moving platforms and are unchanged. This does not add a walkable corridor running through the outdoor mountain mesh: the main connection is a route ridden in an enclosed cab.

Development fixture verification: `godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/jade_incline_qa.gd`. It enters from the live trail and returns from the mine shaft, samples both ~840 m rides every physics tick, verifies the endpoint and collision restore, and checks that a second split-screen viewport stays on its own camera. Android, Windows end-user check, and LAN are not yet verified.
