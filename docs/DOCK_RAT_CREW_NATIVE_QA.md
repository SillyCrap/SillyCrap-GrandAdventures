# Adult rat passenger dock crews — Dec 30

Owner: adult rats are the everyday working population. At passenger docks, show
workers preparing docking ropes and waving an approaching dolphin in.

## Runtime

A single child in the existing passenger network's per-berth effects builder
is present for each constructed port (both existing resident world and streamed
port construction). The actor is scenic: never a registered character, vehicle,
boarding trigger, collision body, quest, ticket or named/canonical role. Existing
porters, children, cat freight watch, actual routes, berths and custody stay
unchanged. No new sounds: existing berth bells and the separate dock soundscape
remain independent.

Two actual adult rat actors per admitted berth, one coiling/gathering a loose
mooring lead and one responding to the actual incoming ferry. They only mount
near a local seat; a remote seat, dormant companion, Bubble World, title or
unconstructed port does not wake them. A near arrival requires the actual
passenger circuit's current and next indices, normalized flight progress and
distance. Departure, berth and unrelated passing boats do not cue the wave.
Both actors share the native moving Cloud Island offset every physics step.

Placement is a bounded supported-side search, **not preordained coordinates**.
The Cloud wide passenger pier, West and Bear broad aprons and Gloom annex have
source-dependent candidate ranges away from the gangway. Native downward
rays require support beneath the two paws and actual coil footprint, matching
height, floor normal, a body beneath the real port network (not a ferry), and
clear body/rope space. An invalid or occupied terrace fails closed; stand
searches are retried no more often than three seconds while a player is near.

Uses original adult rat `assets/models/folk/rat.glb` (source blob
`471254a902f341fa41c422ee69e5a694b20cb37e`), original separate child rat
untouched. Authentic idle animation supplies secondary motion; lower fitted
rest stance remains planted. Two-bone fitted arm solves preserve source limb
lengths. Each frame starts with source rest before sampling authored idle so
immutable omitted animation tracks cannot accumulate previous manual poses.
The shoulder-height signal moves the original right arm and fingers into view,
and gently tracks the approaching dolphin. The original imported grip skin
is sampled once per worker; the moving mooring lead follows weighted (skin
bind times real bone pose) palm vertices, not arbitrary hand offsets. The rope
endpoints on the ground are points measured on the original exact CC0 coil
(`assets/building_parts/yard/g3d_coiled_rope.glb`, blob
`6b9a7f59cdd299f1cc1bdf7ac721592499cbcfc6`). This instance's albedo is
weather-tinted; original baked texture/normal/roughness remain active. The
dynamic low-ring lead uses existing dock art's normal-mapped hemp finish,
with small sag through both palms. This is scenic rope preparation, not a
new tether constraint.

## Native scoped evidence

`godot --headless --fixed-fps 60 --script tests/dock_rat_crew_qa.gd`
uses the authentic original imported adult rat/coil and exact crew script,
with source-derived supporting deck rectangles at each of the four actual
port envelope sizes and fixture timetable/seat state. The four programs
exercise admission/release, actual real palm articulation, both sole poses,
opposite side placement, bob +2.2m, incoming/departing/berthed/wrong stop,
unready/remote-only/no playing, off-edge/obstruction rejection. It does not
assemble the real mountain or run actual ferry passenger custody.

`godot --headless --fixed-fps 60 --script tests/dock_rat_crew_skin_qa.gd`
reads the real native imported skin arrays and binds. 175 sequential pose
frames, sampling every fifth (35 actual weighted mesh frames): closest
point-to-weighted-hand worst 3.107/5.385 mm (inside 14 mm rope radius),
actual weighted toe/foot floor -0.000000057 m, zero source edges longer than
1.8x plus 18 mm grow during either rope or signal action; maximum physically
meaningful stretch ratio 1.397/1.447. Native rendered front, three-quarter,
rope-contact and wave-contact isolated rig views (Godot Compatibility/
Mesa llvmpipe) inspected. The earlier rejected arm pose had more skin
strain and accumulating omitted animation tracks; neither is retained.

These are genuine model, rig and code scope tests, not a completed-world
screenshot, actual physical controller/Android/Deck assessment, live LAN
or all-route traversability certification. Actual loaded world admission is
guarded by the physical ray/clearance checks; future changed docks may have
zero crew if no legal support is found. No release.
