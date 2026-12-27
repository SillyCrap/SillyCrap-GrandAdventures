# Distributed shops — ordinary regional seller preparation (Dec 27)

Owner wants shops distributed through the world instead of all clustering in big markets; preserve existing buildings as scenery/possible other uses. Merchandise and location must be thematic. The owner corrected the Bog direction: **retain its existing tea/exchange retail and use more atmospheric signs; no new planned Bog vendor or relocation.** This is a physical survey, not a live purchase or world build.

## Five recommended transfers to existing themed stores

Coordinates are actual Godot world X/Y/Z metres at measured standing-floor height. Keep each original authoritative seller ID, model, voice, inventory ID, stock price/timer and roster ordering; resolve original region owner at residency and lease the model near players. Don't leave a second copy at High Lake or build a new stall. All original buildings/counters remain in place.

| Existing High Lake seller | Destination and actual source owner | Existing merchandise and thematic fit | Seller (world floor), face rad | Buyer (world floor); nearby native approach |
|---|---|---|---|---|
| Mittens McSpool | Jade Valley Four of a Kind, level.valley.jade.made.BootShop; real counter socket | market_wrap and Ralph Squeaky Bog Boots — footwear/wraps | (-115.1191,-31.26947,-51.9495), 3.106686 | (-115.0423,-31.49718,-54.14816), street (-115.0144,-31.48952,-54.94768), porch (-115.0929,-31.26947,-52.69905) clear |
| Pipkin | Cloud Dock Rope, Hope & Soap, level.ridge.place.made.Chandlery; actual counter socket | market_pickle travel provisions and Walter Cloud-Pilot Helmet flight accessory | (60.1,32.02774,-59.972), -PI/2 | (58.7,32.0343,-59.972), forecourt (57.1,32.03887,-59.972), intermediate (59.35,32.03127,-59.972) and (57.9,32.03759,-59.972) clear |
| Auntie Ginger | Lantern Pass imported red stall, ClimbTowns.stalls[0] | market_cider hot ginger cider for travellers; avoids duplicating Gomez's chestnut specialty | (-76.2,68.99969,-402.3), PI | (-76.2,68.99969,-403.3), intermediate (-76.2,68.99969,-402.8) clear. Front attendant: existing imported stall uses whole-box collision, inside/behind occupied. |
| Juniper | Spires WaltersPenguinTown/WestHoneyMarket negative-bank existing market counter, local x=-7.65, z≈-9.86 | market_slush pine ice — cold mountain specialty | (-18.51491,106.3,-584.9559), atan2(.27472,.96152)≈.2783; local (-7.65,2.3,-11.5) | (-17.77316,106.3,-582.3597), local (-7.65,2.3,-8.8); nearby gallery (-17.6358,106.3,-581.879) local (-7.65,2.3,-8.3) clear. Actual solid counter separates buyer/seller and avoids flight platform. |
| Mugsy | Hanging Teapot on actual cliff path east of Cloud Dock, level.ridge.place.made.TeaStall; original seller/buyer sockets | market_tea honey hot cocoa — existing tea-themed stand; ~55m from Chandlery along separate scenic walkway | (115.6,32.56,-87.15), 0 | (115.6,32.56,-84.85001); use lateral actual boardwalk (114.75,32.63963,-82.65001) → (114.75,32.56,-83.45) → (114.75,32.56,-84.10) → buyer. Direct x115.6,z-82.65 is a sampled gap, not selected. |

Garage Sale sign candidates for the two relocated **wearable** sellers: Mittens (-115.9197,-31.50525,-53.37831), facing 178° outside doorway; Pipkin (60.1,32.03598,-60.822), facing -90° at counter's clear side. Existing Noodles' Lantern Town wearable sign retains its current real seller. Ordinary merchants need no Garage Sale notice unless they actually sell wearables. Stock keys stay unchanged; only world placement and cosmetic region labels change.

High Lake retains seven of twelve named active vendors: Tilly Fir, Fernwick, Tink Snowbell, Wick, Bun Lu, **Wrong-Way Ren (protected map)**, Kiln Mei. Keep all buildings, stall art, roads and NPC indices even at inactive retail façades. Preserve existing Lantern Town Noodles and other established story/quest merchandise. No disablement of protected Three Lantern City map sellers. Five transfers plus existing town locations expand availability without duplicate cast or new buildings.

## Bog and rejected locations

Owner's latest direction retains both existing Bog retail points (Mr. Sticky Fingers, HoneyPotExchange; Auntie Ribbit, TeaStall), exact routines/items/speech unchanged. Atmosphere-fitting modest signs separately, no new relocated merchant in the Bog; subsequent owner direction at 06:45 requests a small character-specific assortment of new cosmetic goods at an existing Bog vendor, handled separately.

**Farm Dairy:** real workshop but no counter socket. Interior door support valid; first exterior yard X54.5..59.8,Z26.8..28.2 samples steep/occupied. Hanging Teapot is the proven themed cocoa alternative.

**Mine Wick candidate:** (-180,159.9999,-806) initially ~2mm native local floor relief, 8.485m off trail. Actual reusable stall fixture (not source world) seller (-180.8563,159.9999,-806.4113), buyer (-178.7831,159.9999,-805.4155), yaw1.123, both grounded/clear; all four native feet supported. However 538-node native standing-clear grid with edge midpoint checks found zero route from any of five real existing JadeMineMouthFire pads to its buyer. **Rejected**, no actual stall added. Keep Wick at High Lake until a genuinely connected existing mine merchant site is found.

## Native checks and limitations

1. Actual lower region builder: level._build_base_paths, _build_terrain, _build_lantern, _build_river, _build_farm, _build_lower_approaches, _build_valley. Native physical ray and .75×1.35×.75 standing boxes at real authored storefront sockets and nearby approaches. Jade BootShop, Chandlery, Hanging Teapot clear support measured; Dairy rejected. Lower final probe clean.
2. Actual high native baked resource (12 nearby cells, 1,130 scatter items and baked mouth collision), actual ClimbTowns Lantern Pass and WaltersPenguinTown geometry. Native rays/standing boxes .82×1.35×.82 confirm Pass stall front and Spires negative-bank stand/buyer (actual floor 106.3 and counter 107.15). Initial preload-only diagnostic dependency errors resolved by dynamic source loads; final native probe clean.
3. Mine retake (4 baked cells, 175 scatter, actual mouth collision, all 5 real checkpoint pads) tests real reusable stall mock and fails connecting route; withheld.

No source edits, purchase, hardware playtest or full end-to-end hero traversal claimed. Actual local native support/access evidence, with runtime integration/purchase and save/LAN/device retests independent. No release.
