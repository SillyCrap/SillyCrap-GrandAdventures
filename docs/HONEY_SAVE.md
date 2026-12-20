# Authored honey persistence

`SaveGame` stores `honey_collectibles_v2` alongside existing resource balances and `honey_left`. It does not put study/debug state into normal adventure saves.

- Each of the 21 finite pots (including shrine and mine) registers at the **authored world site before terrain snapping**. The default ID is centimeter-rounded authored X/Z; pass the old explicit ID when relocating the same collectible to preserve continuity. New IDs don't get removed by v2 restores.
- Each record is `"pot"`, `"taken"`, or a pending world `[x,y,z]` drop. Smashing or still-recoverable theft does not spend the collectible. A cat that reached its den finishes the existing consumption rule; a save during the chase restores one loose drop at the last safe authored anchor rather than persisting an NPC reference. Spilled finite drops keep the same ID and fall back to the safe anchor if far from their original spot.
- A pickup claims itself before it grants honey, even if two local players hit the same Area in one simulation step. Bear emergency refill honey and temporary power-ups are deliberately regenerable.
- Existing v1 saves with valid `honey_left` pairs match by the old half-meter rule. Those old saves cannot distinguish a previously lost uncollected loose pot from one deliberately collected or consumed, so no old missing honey is guessed/recredited. A missing or malformed legacy list does not remove the world's pots.

Native tests: `godot --headless --fixed-fps 60 --script tests/honey_collectible_roundtrip.gd`, then `tests/honey_collectible_cat.gd` with the same flags. Use an isolated Godot user-data directory; tests write temporary user save fixtures.
