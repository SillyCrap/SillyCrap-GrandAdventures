# Falls Arcade market lift

A real 8.41 m vertical platform (160.18 to 168.59 m) in a locally carved shaft at (-38.5, -791.5), connecting the existing hidden rail boarding deck to the south market sidewalk. Step on its marked landing call tile if it is away; when aboard, stand briefly on the center tile to travel. Empty shaft gates protect both stops; riders unload without automatic return. No teleport, no moved cart stops.

Actual Main `high_lake_falls_lift_qa.gd` 14/14: both walks and rides, 380 grounded contact ticks in each direction, upper call from below, both gates, continuous shaft, native rail envelope clear, 12/12 hidden station sightline checks. An extra-wide test hits the same single old LakeTrestleWalkSupports collider with or without the lift; not a new blockage.

Visual refinement: 2,940-vertex upturned hipped roof in market green snowy tile finish, hand-laid eave tiles, aged pegged timber brackets, four hanging paper lanterns, riveted iron cage bracing, mounted signboards and brass call insets. Native style fixture verified all 14 collision transforms and dimensions identical to the ride-tested source. Not tested with a physical device or multiple simultaneous riders.

Mountain integration: continuous 35-section curved snowy rock shoulder follows the actual terrain around the upper lift, preserving the west apron, shaft, eaves and signs. Rock geometry and collision use the same triangles. The side returns are narrowed and lowered near the authored sidewalk and southern connectors to preserve walking clearance. Final actual Main lift suite 14 passed / 0 failed; southern road-to-bridge and bridge-to-road both passed. No changes to the route, stops or lift mechanism.
