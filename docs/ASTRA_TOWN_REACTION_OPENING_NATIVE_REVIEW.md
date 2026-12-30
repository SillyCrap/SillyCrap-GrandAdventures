# Astra Queen opening and town reaction integration — Dec 30

Reviewed exact Astra branch head `f79098f1ab278c4d0063316c1c0ba2676cb941a2` (base `9ae0f1e1a250b0ef8e1b759a65081eaad591e00d`) against actual current main `c864a942e02ec9f9a8dd8fd14f740394982a047a` (Jinx, Wonderland notes and verified Dragon LAN protocol 18). All 13 changed non-checklist Astra paths staged byte-for-byte and Git blob hashes matched. Current protocol18 source used, no collision with Jinx/Dragon runtime paths. Checklist additions merged separately onto current main, preserving Jinx and four LAN dungeon records.

- **Opening cinematics:** actual native focused script `tests/opening_cinematics_qa.gd` on Godot 4.8 Linux headless with imported Queen rig and staged actors, LIGHT_WORLD=1, fixed FPS60: **113/113, exit0**. Distinct plea, concern and resolve performances at 30, 60, 120 Hz, silent listening/jaw closes with actual recording, blink, grips, wing, cape and restrained head movement. Native measured jaw angular delta .05777 rad over 62 frames. Existing story lines and cutscene authority retained; camera safety and continuity assertions passed.
- **Town reaction / chick slide:** `tests/town_reaction_qa.gd` same native profile: **304/304, exit0**. Actual Npc controller and imported rat, ratkid, yak, ordinary badger, officer, chick and ordinary penguin primary rigs tested at 30/60/120 Hz. Braking, turn lead, native listener and customer reactions; existing roles, special actions, injuries and powered behavior excluded. Actual chick sliding animation scope measured maximum foot drift .0000223m. No gameplay collision changes.
- No script errors observed in either scoped run. Neither fixture is a full rendered mountain playthrough or physical-device test. Network opening visual, full cutscene shots in the real world, physical hardware and additional cast/other cinematics remain open. Summit Bear final cinematic is a checklist design while Claude rebuilds that area. No Jinx, dungeon gameplay or release changes.

Reproduce from an isolated user directory with imported project:
```
LIGHT_WORLD=1 godot --headless --fixed-fps 60 --script tests/opening_cinematics_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 --script tests/town_reaction_qa.gd
```
