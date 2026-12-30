# Wind-Bell cow-folk and hoofway

> **Moved, Dec 30.** The ten of them, with their names, jobs, looks and what they say, live in the new fort on its own crag now: `scripts/world/saddle_folk.gd` (`COWS`), [Lantern Pass and Wind-Bell](lantern-pass.md), checked by
> `tests/lantern_pass_qa.gd -- part=folk`. Below: how they were made, and the old fort's hoofway.

Wind-Bell Fortress is a cow-folk settlement. Its four original local names and
dialogue are retained, with six additional villagers (millers, dairy/feed
farmers, a terrace gardener, traders and a porter). They use Carl's actual
textured cow rig, but are distinct NPC identities, not character-picker Carl.
Each has its own stature, gait timing, color finish and removable chest-rig job
wear. Normal Carl keeps his original model, awards and behavior. The village
population waits for the assembled Main/Folk owner, including graphical boots.

Each resident has a short round along the locally surveyed terrace or
courtyard, with rest/work/sales stops. The local milk and trail-bell traders
use the existing proximity shop behavior. Villagers have real physical
capsules and contact the terrain, floors and walls; they do not add a blocking
body to the narrow pedestrian lanes (the existing dock-worker approach).
Dialogue and proximity trade remain available. Direct bump/headbutt reactions
for these nonblocking villagers are deferred until a future pass can fit
interaction hitboxes or full-body actors safely clear of the walking routes.

The approach's old chord crossed the last raised Lantern Pass cliff
foundation. The hoofway now follows the rock shelf around the western side
of the intact building and stair, then rejoins the original approach. The
inner lane shifts gently west only after going through the gate to leave a
usable passage beside the belfry stair rail. The foundations, gates, bell,
stair flight and windmill are not removed or weakened.

The scoped native corridor QA
(`tests/windbell_hoofway_corridor_qa.gd`) samples the real 4 m heightfield,
actual eight raised shelf footings, actual fortress collision and the original solid checkpoint bowl; 978
lane/shoulder probes found no foundation or headroom obstructions (including
two parallel walking lanes around the courtyard brazier), with
minimum floor normal Y of 0.843. The production Main QA
(on the new crag it's `tests/lantern_pass_qa.gd -- part=folk` and `part=more`) checks species rig, unique names and finishes,
grounded NPC rounds, independent two-player movement to the mill courtyard and
back, and the original windmill and bell sensor.

The companion live-routine fixture (`tests/windbell_cow_routines_qa.gd`)
runs 40 seconds of ordinary resident physics on the exact fortress colliders.
All ten pass: 199–200 of 200 samples grounded, and 0.72–5.12 m away from their
initial locations with 18–79 animated walking samples. In particular, Juniper
now works on the continuous upper lane rather than attempting to step up
through its raised timber edge.

Final assembled Main regression passed all ten live resident routines and a
complete two-character walk out and back (14 outward waypoints and 14 return
waypoints), with the original five checkpoint pads, checkpoint collider,
animated windmill and bell sensor intact. No jumping was used.
