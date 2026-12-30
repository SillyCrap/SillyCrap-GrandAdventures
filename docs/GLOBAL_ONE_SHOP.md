# One active retail outlet per named location

This builds on the single Honey Bog outlet. A physical retailer and the logical product/stock owner are intentionally separate: an original SKU's saved key, price, inventory, and restock time stay stable, but it can only be purchased at its mapped active physical seller. Restore adds only newly metered stock keys; it does not overwrite saved ledgers.

| Location | Active retailer | Consolidated former outlets |
|---|---|---|
| Lantern Town | Noodles | Honey Fern, Carl, Belton |
| Jade Valley | Mittens McSpool | boot shop, unchanged |
| Cloud Dock | Pipkin | Mugsy; tea stop remains scenic |
| Honey Bog | Mr Sticky Fingers | Auntie Ribbit tea hangout retained |
| Upper terrace | Granny Ram | unchanged |
| Lantern Pass | Auntie Ginger | Gomez chestnuts keep original SKU |
| Wind-Bell Fortress | Copper Nose | Cloud Cream Mei milk; former dairy seller remains a resident |
| Spires | Juniper | relocated earlier, unchanged |
| High Lake | Wrong-Way Ren | remaining market merchants retained as NPCs |
| Three Lantern City | first authored Mountain Paper & Ink Keeper | all original city counter SKUs, protected map included |
| Cheeks Boot Camp | Cheeks at the existing trading stall | unchanged |

Other named places remain without an added retail outlet. Existing individual paid lessons/entertainment (Walter, Alf, Ralph) and ferry travel are services, not additional merchandise storefronts. Old merchants remain in world, alongside their buildings, props and quest identities. Existing shop IDs for permanent wearables preserve per-seat per-character ownership, not global unique copies.

Any actual Thief Cat theft closes the complete physical outlet, including other unowned accessories, ordinary goods and maps during the same authoritative 180-second deadline. Individual map SKUs remain protected from direct theft. Normal sold-out does not close an outlet. Already owned wearable fitting remains free and usable. The unavailable shop is identified by the original wanted poster on its modest sign; return to stock removes it. Only signs near local players lease visuals, and the signs have no collision. Local occasional closed-shop voice uses one of three original Kokoro clips at the existing on-camera nearby pass gate (40% chance, 45–70s cooldown, -16dB, max 13m). No new physical vendors or global visual residency.

## Native Godot verification
- Actual scoped lower terrain/world/site purchases and sign support: 14/14.
- Actual scoped upper terrain, High Lake/Pass/Spires/Cheeks Boot Camp/Wind-Bell Fortress site purchases and sign support: 19/19.
- Complete Three Lantern City generated scope, 30 cells and 64 guild blocks: 8/8. (The city has been rebuilt since, Dec 30: [three-lantern-city.md](three-lantern-city.md). Same shop, same keeper, on Paper Street; `SHOP_REGION=city` checks it there.)
- Real independent ENet host and guest: 20/20 and 18/18; exact ordinary logical SKU purchase at consolidated physical seller, closure projection and protected map/old map regressions.
- Ledger-only existing regression: 17/17 checks (existing shutdown warning for retained resources).
- Source check-only: high_lake_market_qa, shop_distribution_qa, shop_stock_live_qa. They are updated for the intentional consolidated counter semantics, not claimed re-run as full whole-world gameplay.
- All three original audio WAVs decode. No claim of physical-device test or full rendered walkthrough.

Integration note: the standalone narrow NPC patch is deliberately separate: apply only the two relevant _keeper/_serve hunks to the latest shared script to preserve concurrent bear/finite-pot and townsfolk gameplay edits. The voice WAVs are independently supplied by the root coordinator.
