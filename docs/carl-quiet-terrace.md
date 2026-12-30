# Carl's Quiet Terrace: playable first build

> **Moved, Dec 30.** It's up on Wind-Bell's crag now, outside the last bend of the hoofway ([Lantern Pass and Wind-Bell](lantern-pass.md); `scripts/world/wind_bell.gd`, `_quiet`). Below: the first one, whose script stays as a file.

- **Placement:** the lee-side fold west of the Wind-Bell hoofway, below and outside the bell courtyard. Follow the signed side trail off the climb near `(-92, -452)` (world X/Z) and turn back by the same trail.
- **Concept target:** [Quiet Terrace reference](https://drive.google.com/file/d/1aHgwDoCyLVbYPCGhVNXY88_nJj4DdT8W/view?usp=drivesdk). This pass adds two sheltered plots, a timber and slate resting spot, a dry swale with low boards, and wooden guards at the outside drop. It is not a second settlement.
- **Shared systems:** the exact HighMountain ground drives the side trail; the green material uses the shared terrain field inside a limited footprint. No additional regional shader layer, water stream, or fluid collider. Keep the swale dry until a stable upstream spring and downhill discharge are identified.
- **Carl:** same existing NPC and flirting schedule, no new resident or teleport. A later pass can add a timed visit only once his original route and the whole NPC path are verified.
- **QA:** `godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/lantern_pass_qa.gd -- part=more` (where it is now; the old place's own two tests went with it).
- **Open:** source/outlet for a trickle, irregular timber/rock finish, and a separate area grade after live visual validation.
