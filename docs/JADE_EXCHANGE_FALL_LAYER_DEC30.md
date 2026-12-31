# Jade Exchange underground fall layer regression (Dec 30)

The surface canyon's horizontal footprint overlaps the separate Jadeite Mine Exchange chamber at roughly Y=-205. The surface canyon `lost()` predicate matched the underground chamber before the original deep underground fall plane could be chosen. Real Pets therefore died/respawned even while attempting to stand on the authored Exchange floor; this prevented grounded map and daughter destination observations.

Fix only the fall-layer dispatch in `Valley.fall_limit`: classify Y below -150 before consulting the surface canyon and waterfall predicates, retaining the existing underground death plane of -230. Ordinary surface canyon behavior remains unchanged. The Queen's cave and its approach are at much shallower elevations (including the Royal Path). No terrain, buildings, minecart, encounter difficulty, or route geometry changed.

Two existing full-Main test fixtures were also inside the authentic solid JadeExchangeHallFire hitbox. Move those fixtures to the existing signed Exchange walk waypoint (-38,-205,-118), and let the actual actors ground before observing them. This is a test-only position correction; neither the fire nor any other world prop moves.

Native Godot scope:
- `tests/jade_exchange_discovery_qa.gd`: 14/14, exit 0. Builds original native shaft/chamber/Exchange/kettle and original Stiffles and Larry. Verifies failure cause, original mine death plane, unchanged surface canyon behavior at the same XZ, old fixture hitbox overlap, grounded-only pin acquisition, independent seat markers and shared discovery, duplicate prevention, and actual daughter destination classification.
- Existing `tests/jade_exchange_kettle_lane_qa.gd` scoped local route run: both original rigs traversed all nine signed waypoints each and reached the actual checkpoint trigger, exit 0. Old direct Larry line still contacts the kettle (expected).
- Before the fall-layer correction, fresh real actors in the discovery scope failed to remain in the chamber (5/11 preliminary checks).

See `qa_evidence/jade_exchange_fall_layer.log` for both successful native runs. Full Main five-region and narrator travel/UI tests have updated fixtures but were not rerun end-to-end in this scope; no physical Android or LAN device certification or release is implied.
