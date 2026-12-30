# Jinx physical mishaps and cleanup

Original solid-body piano and cast-iron anchor are prepared; authentic Jinx creature model is still awaited from the owner. The Main asset gate remains closed without the real model and verified manifest: no live encounter or release.

- [Piano master and evidence](JINX_PIANO_ASSET.md): original walnut PBR, 88 keys, 22 matched breakaway pieces, 120 kg. Genuine solver impacts conserve fragment mass; a hard hit breaks wood and a gentle landing leaves it intact.
- [Anchor source](../tools/art/jinx_anchor/README.md): original forged iron PBR, open towing ring, 160 kg supported by volumetric measurement, 21 convex collision hulls preserving gaps and the open ring. Hard landings keep metal intact. Editable Blender masters retained.
- `scripts/world/jinx_drop_planner.gd`: support/headroom probes, bounded lead, captured plan and recheck; no moving warning with player, forced drop onto cliff or under roof.
- `scripts/world/jinx_heavy_tow_worker.gd`: original adult rat model, walking from supported behind stance, two-arm rope handling, real force at anchor ring; finishes only after physically moving the heavy intact body. Light debris uses existing walking/crouching cleanup worker.
- `scripts/world/jinx_bad_luck_director.gd`: per-seat offline-only orchestration of shadow, captured native drop, actual contact to intended player via normal knock, material sounds, debris collection or heavy haul. Rejects non-authentic encounter sources; not registered with Main. Wait for owner's Jinx rig and actual encounter before wiring narrator and live gameplay. Network authority needs dedicated testing. No checkpoint/save modification.

## Native scoped evidence
Godot 4.8, isolated test scenes, not whole-world or hardware playtest:
- Piano 34/34.
- Anchor import 42/42 and compound impact 14/14.
- Planner 8/8.
- Weighted drop regression 20/20.
- Actual anchor native tow 6/6 (~3.34 m hauled before cleanup).
- Director 9/9, both actual original props with local target fixture, frozen warning, actual contact, authentic cleanup and teardown. No simulated test target admitted as a live Jinx.
Logs in docs/qa_evidence and anchor source folder.


Follow-up: [gated route and actual collision/ownership](JINX_ENCOUNTER_ROUTE.md). **Owner Dec 30 07:54–07:55 CST:** a Jinx curses whichever actual player hits it (seats 1–5, never implicitly P1), or the powered townsperson that actually collides with it while honey-high/giant. Curse belongs to that individual, persists after the power-up ends, and cannot transfer to a spectator, other seat or replacement occupant. Use native hit and synchronous powered collision receipts; do not make townsfolk target Jinx as an enemy. A gloved NPC's ordinary approach is not a punch; add only if a real committed hit is subsequently verified. NPC mishaps use ordinary hit reactions and the same weighted physical drops/rat cleanup.