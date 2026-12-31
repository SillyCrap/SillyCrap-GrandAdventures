# Temporary Wonderland test access — Dec 31

The owner authorized a replaceable temporary connector while Claude finishes the real hidden tree. This is deliberately a developer visit, not the final entry, not a teleport for the production quest and not a public location reveal.

From an ordinary offline adventure: Pause → Settings → Extras → Cheat Codes → Enable for This Session (primary local seat). Select WONDERKEYS for all five temporary keys, then WONDERLAND — Test Visit / Return. Entering mounts Claude's actual Wonderland scene at the existing HERE and places the current selected player on a real authored slab support patch. No terrain, signs, paths, quest/map pins or ordinary checkpoint changes. Repeat WONDERLAND to restore the exact original position, or select Return to Checkpoint while visiting (this returns to the exact original position instead). Toggle WONDERKEYS off to clear the temporary key lease. The existing save and network admission guard refuses active visits/test keys.

No ordinary campaign character reward is implemented, and a test key cannot satisfy earned proof. The four currently authored doors/rooms (red, chess, lightning gate, cage) can be entered. The mouth has no room yet. No placeholder characters or room geometry are invented.

## Integration and replacement

- `scripts/story/wonderland_test_visit.gd` is the removable, seat-owned preview adapter. The actual original Claude `scripts/world/wonderland.gd`, door, room scripts, effects, art/audio and geometry remain unchanged. Build on demand instead of startup.
- Exact current baked terrain measured y106.51–147.87 across the local surveyed rectangle. The shaft top was y104.26, the ravine top y91.55; this authored space is below the current terrain in the surveyed rectangle. The physical tree, floating boulder, root bridge, terrain opening and teapot exit are **not yet authored in the baseline used here**. Claude can replace the temporary adapter with the real hollow, continuous fall and return logic.
- The current local seat alone receives the dev preview metadata, per-camera visual environment/layers and nonlethal fall protection; normal character swaps are refused during the visit. No unrelated player/camera/ordinary checkpoint movement is made.
- LAN and streamed worlds are refused. No physical Android/Windows/Linux device playtest or full world/room walkthrough has completed. On-device startup and performance remain unverified.

## Native scoped verification

`tests/wonderland_visit_qa.gd` was tested against authenticated exact source commit 6a12416, with current baked terrain, actual native Larry and Stiffles, actual Claude binary meshes, audio and all three genuine room constructors: 23/23 exit 0. It settled both players on real baked mountain collision, entered via the actual code path, settled Larry on the authored slab, confirmed independent second-player position/camera, exercised actual door proof and room construction at the three door positions, recovered a fall without death/checkpoint changes, verified unchanged wallet serialization, restored original support/camera and cleared the save/network lease. Room access checks position the player at each door rather than proving continuous walk/jump/puzzle completion; final Larry fart-flight entrance and root bridge cannot be tested until those sources exist.

## Added by Claude, Dec 31

- **The cage's room is there**, and it lies below the ravine's floor (the court's floor is at local y -12.6). The visit's own fall limit (y 1.5) would have carried a visitor out of the cage halfway down, so the adapter asks the realm now: `wonderland.lost(global_position)`. Keep using that; the rooms aren't all inside one box.
- **Lamps.** The ravine's lamps light layer `1 << 2`, the rooms' `1 << 3`, and neither shines into the other. The adapter moves the visitor's meshes to whichever they're in (`wonderland.lit_by(global_position)`) and puts every one back on the way out, including anything put on during the visit.
- **A cage opened with a test key** finishes its ride before it locks: it stays for anybody who's down there, brings them up, waits till they're out, and only then goes back under the slab.
- `tests/wonderland_visit_qa.gd` expects the four doors and checks the court and the well don't count as a fall: 26/26. `tests/wonderland_door_proof_qa.gd` unchanged: 50/50.
