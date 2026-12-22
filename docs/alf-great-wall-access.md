# Alf's Plateau Farm to the Great Wall

Owner reported the route unwalkable on December 21. A real player walk
reproduced the overlapping raised market approach at the mine fork: an
original terrain collision triangle was 74.2 degrees. The public road now
curves south of the raised arcade and meets the original mine spur at a
clearly defined fork near (-40, 145.5, -743), with a short localized grade
transition. This does not alter market, bridge, wet-tunnel or mine entrance
heights. A second real-player test reproduced a stray vertical heightfield
triangle at the wet tunnel's rounded exit (x=-23.75, z=-778.25); the carving
now follows the first six meters of the actual supported exit apron,
without changing the vault, weather zone or mine bores.

From the farm, take its boardwalk back to the signed junction, follow the
upper mountain switchbacks west, then follow the lake/market fork to the
south wet tunnel. Walk along the curved lantern market sidewalk, across
the stone bridge and through its far gate. The same route returns to Alf.

Native Godot 4.8, assembled Main, real controlled characters with no jump or
mid-route placement: Stiffles completed the outbound journey (217 waypoint
arrivals) and returned (129); Larry completed the final revised route in
both directions (258 arrivals), including the formerly blocked wet
tunnel exit. 1,125 native grade samples max 18.61 degrees with zero >35
degree faults; 75 native clearance probes at the corrected exit passed.
The new grade also passes in the combined mine candidate. Physical Steam
Deck/Windows hardware review remains open. No release.

Regression commands (use a disposable user-data directory):

- `godot --headless --fixed-fps 60 --script tests/alf_to_great_wall_qa.gd`
- `godot --headless --script tests/alf_market_fork_grade_qa.gd`
- `godot --headless --script tests/alf_wet_exit_clearance_qa.gd`
