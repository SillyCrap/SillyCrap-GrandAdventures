# Honey Bog wardrobe: waves 3–5

The sole actual retail counter remains the HoneyPotExchange (Mr Sticky Fingers).
Adds eighteen real fitted cosmetic SKU entries for six ordinary playable
characters. No new shop, collision, stat, damage, physics or rig edits.

| Selected character | Three wearable choices, gold |
|---|---|
| Belton | Mud-Wrestling Mitts 4, Marsh Champion Buckle 3, Horn Bells 2 |
| Cheeks | Rain Cadet Plume 2, Marsh Service Medal 3, Rain Cadet Pack 4 |
| Granny Ram | Spectacle Chain 2, Crochet Shawl 4, Knitting Basket 3 |
| Alf | Lotus Earring 2, Festival Anklets 3, Mushroom Tassel 2 |
| Casey | Rubber Duck Hat 2, Bog Derby Pennant 3, Mud Gaiters 4 |
| Gomez | Firefly Hatlamp 4, Detective Magnifier 3, Tackle Pouch 3 |

Art contracts and fit provenance: `BOG_COSMETIC_WAVE3.md`, `BOG_COSMETIC_WAVE4.md`, `BOG_COSMETIC_WAVE5.md`. Paired mitts, anklets and gaiters remain a single SKU each, with individually authored attachment pieces. Belton's cosmetic mitts are visually hidden while the combat gloves power is active; this does not affect ownership, equipment choice, movement or combat. The original rig bones and signatures remain unchanged.

Per selected character only, current shop inventory uses three eligible native
assets. Purchased items disappear from the buy list for that owner, remain
free to put on or remove from Inventory. The normal existing independent
seat ownership, host authority, wallet and whole-site theft closure are
unchanged. Stock rows migrate through the existing ledger only for the
new IDs; no existing ownership, stock or saved deadline is discarded.
No new all-world visuals are leased; equipped gear alone imports and mounts.

## Native Godot 4.8 scoped gameplay QA
- Six actual Pet models using the original authored HoneyPotExchange/building, native wardrobe UI purchase buttons, real gold and stock ledger, equipped native bone meshes and paired pieces, unchanged collision, old save migration, independent wrong-character rejection, permanent ownership, free individual slot removal/re-equip: Belton 16/16 (also glove power visual priority), Cheeks 14/14, Granny Ram 14/14, Alf 14/14, Casey 14/14, Gomez 14/14.
- Real independent ENet host Belton 8/8, guest Cheeks 13/13, actual replicated three equipped groups, authenticated guest purchases/duplicate denial, separate wallets, private rows, free removal. Initial test harness cold-start wait exceeded 18s; clean simultaneous-start retake with bounded longer readiness wait passed.
- Total 107/107 final checks. No device playtest or full animation-motion visual claim; fit art supplied by measured native/actual source model art work.
