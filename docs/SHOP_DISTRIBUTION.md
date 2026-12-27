# Distribute existing shops along the mountain

Owner direction: less concentrated shopping; use surroundings, not new shops on every corner. Five of the original 12 High Lake sellers now occupy surveyed, existing physical counters; 7 remain at original High Lake locations (including protected map seller Wrong-Way Ren and Wick). The old buildings/stalls remain scenery and original walking lanes, market crowd and architecture are unchanged. Do not duplicate the seller or move the ledger. Bog's existing retail is explicitly retained.

| Seller (exact existing ID) | Existing counter | Ordinary stock unchanged | Wearable |
|---|---|---|---|
| Pipkin | Cloud Dock Chandlery | pickled roots | Walter Cloud-Pilot Helmet |
| Mugsy | Hanging Teapot, separate Cloud Dock cliff walk (~55m away) | hot cocoa | — |
| Mittens McSpool | Jade Valley BootShop | bundle wraps | Ralph Squeaky Bog Boots |
| Auntie Ginger | Lantern Pass red stall front | ginger cider | — |
| Juniper | Spires WestHoneyMarket stall | pine ice | — |

Canonical authoritative site transforms in `scripts/high_lake_market_plan.gd` retain source porch transforms for architecture. Existing roles, species rigs, voice, height, products/prices, NPC work clip cycles, seat wallet semantics, per-vendor stock keys/capacity/restock, map eligibility, inventory and save schemas stay unchanged. Relocated logical actors enroll once even when High Lake geometry is absent; no eager model loads added in the real streaming world. Their stock and network identities use the same host/guest source. No new vendor art or worldly geometry. Wick mine shoulder was rejected because native clearance alone did not give a walkable route from any of five mine checkpoints; leave that shop alone.

Garage Sale signs for Pipkin and Mittens travel to their new exact supported counter-side transforms. Sign and authentic Thief Cat paper use existing local streaming behavior, full theft/restock chronology and no collision. Lantern Town Noodles remains unchanged.

## Native evidence

Godot 4.8 scoped original lower region builders (Lantern, farm, ridge, valley) and selected native high mountain terrain/collision/scatter (15 cells; 1507 instances), actual existing Spires, Lantern Pass and High Lake shops:
- `shop_distribution_qa.gd` 17/17 lower; 10/10 high. Real original NPCs enrolled once, actual seller/customer support, grounded/nonblocking actor, actual button-edge ordinary purchases exact price/stock, no sale at old two wearable porches, real helmet/boots purchase new location. Protected map catalogue untouched.
- `cosmetic_shop_signs_qa.gd` 28/28 native physical signs at three current sites, fresh actual assets, no new obstruction; wind arrival, settle, restock blow-away, local lease behavior retained.
- `cosmetic_wardrobe_qa.gd` host9/9 guest12/12 real ENet, relocated Pipkin wearable purchase host authority/numbered seat and free equip/remove.
- `lan_shop_map_qa.gd` host20/20 guest17/17 actual ENet map purchase, renamed no sellers, Mugsy ordinary cocoa stock theft/restock.
- Broader High Lake market QA expectations updated to use actual relocated sites / remaining work loops; not a full native mountain replay. No physical device or full Internet relay claim. No release.
