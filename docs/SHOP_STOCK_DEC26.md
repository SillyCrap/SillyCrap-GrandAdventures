# Existing shopkeeper stock pilot — Dec 26

Use current real merchants, not generic or newly teleported shops. The existing Lantern Yard and High Lake bridge market have actual counters and named sellers, with earlier native walking/market tests in trail_markets_qa, high_lake_market_qa, high_lake_market_route_qa, high_lake_market_live_animation_qa and high_lake_market_gaits_qa. See scripts/world/lantern_yard.gd, scripts/high_lake_market_plan.gd, scripts/folk.gd, scripts/npc.gd. Current purchase effects stay intact (temporary treats/powers, not falsely presented as persistent inventory). Police stations remain distinct services, and song/insult/flight lessons/weather/quest-critical items are not finite stealable stock.

| Actual existing seller | Actual item key | Gold |
| --- | --- | ---: |
| Honey Fern (Lantern) | honey | 2 |
| Noodles (Lantern) | noodles | 3 |
| Tilly Fir | market_chestnut | 1 |
| Juniper | market_slush | 1 |
| Mugsy | market_tea | 1 |
| Pipkin | market_pickle | 2 |
| Fernwick | market_fern | 1 |
| Tink Snowbell | market_bells | 2 |
| Mittens McSpool | market_wrap | 2 |
| Wick | market_lantern | 2 |
| Auntie Ginger | market_cider | 1 |
| Bun Lu | market_rice_cake | 2 |
| Wrong-Way Ren | market_map | 2 |
| Kiln Mei | market_ceramic | 3 |

Initial tuning: physical goods have 4–6 units each, 180 active gameplay seconds restock after depletion. Qualified ordinary shopkeeper + exact item key, not transient node id. Every 5 active minutes, 12% chance for ONE eligible item globally to have all units stolen by Thief Cat. Other goods unchanged. No repeated theft while sold out and no reroll on reload or distant region evict. Protect main/quest-relevant stock; initially the pocket trail map is excluded from theft to avoid confusion with actual quest compass, and core Lantern power-up stalls remain theft-protected in early game until balancing. Services unaffected. Manager checks next restock timestamp rather than waking every shop each frame. Only host/offline updates; per-seat spend must succeed before existing effect and shopkeeper action, reserving a last unit to prevent reentrant races. Show stockout and remaining time when player talks/buys; no always-on HUD or out-of-sight cat model. Actual wandering thief animation later when Astra can polish it.

Standalone stock engine native 17/17: seeded schedule, exact single-item theft, protected item, fixed timer, JSON persistence, no duplicate paid last unit, failed spend rollback, pause/guest freeze, 30/60fps. Live source Main on the complete native reference world: 20/20 checks, actual Mugsy interact decremented P2 wallet and real stock, same button event could not purchase twice, remote and insufficient-funds purchases denied, normal depletion/replenishment exact. A forced-chance QA cycle stole all of exactly one eligible item, protected/other items unchanged, actual vendor pitch explained stockout, SaveGame roundtrip preserved 130 seconds remaining, and purchase worked after refill. No new release. More physical shops and individually authored optional quests are next.
