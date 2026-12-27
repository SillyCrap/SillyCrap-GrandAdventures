# Owner-authored alternate-dimension location register

**Source:** Owner-authored GameSideQuests.xlsx, reconciled against source main af45545082d1e8598fc21add6aa90c6718cb6b8b (later docs-only aa14bd7). It specifies all 26 Tarot rows and five capture-beast locations. This supersedes outdated suggested location tables, including the old Honey Bog proposal for #1 and former missing-16 artwork note. The actual first Moldfang encounter is at Rider–Waite and remains active. **Card #2 remains held until the owner evaluates the battle.**

`scripts/world/alternate_dimension_location_registry.gd` and `docs/alternate-dimension-locations.json` are read-only preparation. No new encounter activation, new portal, NPC replacement, spawning, capture authority, save change or Honey Pot award. The original `TarotChain.AVAILABLE_ENCOUNTERS={1:"rider_waite"}` remains unchanged. All site rows retain exact owner workbook location spelling. An authored location is not evidence of a safe portal coordinate.

## Tarot location/ordinary geography alignment

| Card | Exact owner location | Existing source location / public approach, not new boss arena | Preparation |
|---|---|---|---|
| 1 | Mansion | ScaryMansion / HauntedMansionFire | existing #1 only, native Moldfang |
| 2 | Medusa's Hut | MedusaHollow / MedusaHut / MedusaHollowFire | original Medusa remains ordinary; separate native Serpent Queen; **hold** |
| 3 | Cave | BeeCavern / BeeCaveMouthFire; existing BeeCaveDryFloorFire inside | actual Wasp Queen native distinct from ordinary Bee Queen; next later candidate |
| 4 | Boot Camp | CheeksChickCamp / CheeksChickCampFire | model candidate, not deployed |
| 5 | Monk | StifflesMonkForest under Three Lantern City / authored forest loop/shrine/Cedar Rest | model candidate; select separately verified local return; Lantern Pass/city fires are approach |
| 6 | Windmill | WindBellFortress / animated WindWheel / WindBellFortressFire | model candidate; existing windmill is best code match, validate owner's pictured site |
| 7 | Boots And Pants | actual relocated BootsAndPantsClub / BootsAndPantsSpiresFire | model candidate; not old turnout |
| 8 | Bear Summit | BearCrag / BearPeakTrailFire | model candidate; Medusa must withhold activation until ordinary Bear defeated |
| 9 | Bee-Lantis | GrandBeeLatis / BeeCity behind real private gate | model candidate; enforce story-gated access; do not create public portal or guess return |
| 10 | Spawn Location by Latern Town | old LanternTown start / legacy lantern_town return | ordinary Cop's Mule owner label; authentic Tarot model not verified; never new StumpHome |
| 11 | Penguin Flying Zone | WaltersPenguinTown / SpiresCenterFire | authentic boss model unverified; keep launch/landing corridors clear |
| 12 | Alf's Farm | AlfsPlateauFarm / AlfsPlateauFarmFire | source candidate; **upside down floating** rag-doll, not ordinary upright Alf |
| 13 | BeltonsIron | MountGloomWharf / BeltonsBrassworks / BrassworksYardFire | source candidate; use freight-side geography, not active rail/ferry |
| 14 | The Old River | current River source | source candidate; exact river reach ambiguous, no return guessed |
| 15 | Mines | JadeMine / JadeMineMouthFire | source candidate; choose real side chamber, not cart track |
| 16 | Lantern Town | lower LanternTown, NOT Three Lantern City/Jade Valley | workbook character exactly **MISSING? / Mayor?**; artwork restored and corrupted Mayor Chuanshan candidate; owner identity ambiguity remains, no ordinary mayor substitute or activation |
| 17 | The Lake By The Bridge (Bridge) | HighLakeAdventure / GreatWallLakeshoreFire | Dark Gomez model candidate; not earlier warming stop; verify selected lake shore |
| 18 | PirateDocks | PirateCatDocks / PirateDocksQuayFire | Feral Honey-Thief candidate, ordinary cats untouched; public quay, no Part II unlock |
| 19 | LanternCity | Three Lantern City / ThreeLanternCityFire | authentic Plague-Swarm Rat model mapping unverified; no ordinary rat substitutions |
| 20 | Bog | HoneyBog / HoneyBogDryJunctionFire | authentic Riot-Croak Ralph mapping unverified; do not use happy ordinary Ralph |
| 21 | RefuelStation | TwoSpoonsIceCream / TwoSpoonsApproachFire | authentic Black-Siren Patrol mapping unverified; actual station vs separate snowy outpost distinguished |
| 22 | Any Location Next To Bush | owner gives flexible area, no site selected | authentic Berry-Mad Jui Jui mapping unverified; real eligible bush and walkable precinct need survey |
| 23 | Bridge | best current source candidate HighLakeAdventure/LakeInletBridge (Great Bridge / market) | authentic Shadow-Ferry Dolphin mapping unverified; other bridges exist, confirm specific landing before placement, never board deck/station |
| 24 | Coliseum | PitColiseum / PitColiseumFire | authentic Ring-Tyrant Slug mapping unverified; no ordinary slug or sparrer substitution |
| -1 | StifflesHome | StumpHome / StumpHomeFire | final encounter after #24; authentic Feral Stiffles mapping unverified; hidden-home ordinary gameplay unchanged |
| 0 | End | reward only | **The Fool, no boss and no portal** |

Only 1–3 have exact deployed native Tarot model paths in the actual catalog. Existing rig/intake registers establish candidate-only 4–9, 12–18; no real deployed native path is asserted for those. Direct current Tarots folder has seven newly unnamed Meshy export archives and known individual source archives; do not identify or distribute unidentified files by order. No ordinary cast rig, capture beast or unrelated silhouette is a replacement. Original sources and review candidates stay separate.

## Five capture beasts (owner workbook adds actual locations)

| Exact workbook name | Exact workbook location | Existing native capture model | Identity status |
|---|---|---|---|
| Huli Jing | Monk | Phantom Blizzard Fox | species-based alias match from distinct owner concept/model roster; confirm exact alias before enrollment |
| Niuhu | Spawn Location by Latern Town | Niu Hu the Crushing Chasm | direct phonetic source name; old spawn, not new hut |
| Yang Yanguai | BeltonsIron | Thunderhorn Bellwraith | species-based alias match; confirm exact alias before enrollment |
| Fengxi | LanternCity | Tusker Boar Demon Fengxi | direct name; actual Three Lantern City |
| Xianhe | Bridge | Shadow-Wing Crane Xianhe | direct name; Bridge location owner-confirmed, specific crossing/landing needs confirmation |

All five actual native rig scenes exist (same as independent dev capture actor catalog). **Jade Chrono Talisman** is the capture-watch device, exact equipped model and separate plaque source; workbook has no assigned device placement. Do not link capture to the adjacent Tarot card or require that card merely because the workbook shares a row. Neither ordinary actors nor Chinese Four Perils nor Tarot seals substitute for capture ownership. Doc/Marty can explain the independent capture system later; no device grant or capture spawn yet. 

## Physical preparation and next implementation
- All listed public fire names/site IDs are from original `upper_route_checkpoints.gd` or legacy lantern_town registry, not static guessed XYZ. Existing public fire is reference/return only, never a new boss spawn. Source script/node identities are checked, and ambiguous locations deliberately have **no selected return**. `resolve_owner(level,id)` requires the real Level source and exact unique mounted owner plus exact child if applicable; a deferred or missing owner fails closed. `inspect_existing_return` is read-only: requires real admitted host/Main, authenticated registered seat, exact current Campfire and Game registered per-seat pads, calls existing native standing-floor/edge/body-drop check. It always reports `portal_ready:false`, regardless of an existing public return; does not queue streaming, move a body, grant game state or spawn anything. Call during native physics-safe stage. It is not ordinary-world fallback authority.
- Existing geometry/route evidence (historical, not a fresh portal certification): mansion actual boss/collision tests; Medusa real Hollow route; Queen cave native dry checkpoint/cold deep hall; Cheeks camp scoped native route; `landmark-placement.md` forest native two-hero loop; `WIND_BELL_COW_FOLK.md` physical windmill and timber route; high lake market/access route and existing two five-seat lake fires; `brassworks_qa.gd` actual freight route; pirate docks native walk; actual Beelantis access tests; actual city owner/collision/checkpoint tests. The source-only QA here imports models and validates existing owner/return registry, not actual traversal at each future entrance.
- First next real placement after owner approval: #3 Queen cave approach, exact local dry safe floor and per-seat return reservation, separated from hall story/turtle/gates. Design and visually review enraged dimensional arena with actual Wasp Queen. Do no #2 before owner evaluates. For confirmed capture sites, inspect actual terrain and reserve distinct local approach/return/battle clearance outside city safe-zone NPC, camp checkpoint, rail/bridge/ferry/yard routes. Build no terrain modifications until exact portal approach signed off. For Bridge/Old River/bush/old spawn, first identify exact intended owner site, distinct from adjacent route. Test both local and remote seat collision/return, animations, authority and duplicate reward prevention before live enrollment. All later encounters remain off by absence of verified implementation, not a production user preference toggle.

## Honey Pots and town dungeons: independent next design
Owner previously specified extra required Honey Pots for super-bosses. Current ordinary `HoneyPot` collectibles are finite physical honey items managed by `honey_collectible_save.gd` with ordinary wallet effects; existing `TarotChain.required_pot_entitlements(slot)` exposes a sealed-card entitlement list, not a delivered Honey Pot, not new inventory and not an endgame completion gate. Recommended future design: explicit persistent, seat-scoped unique story reward entitlement/receipt after actual authenticated encounter completion, distinguish required quest pots from spendable/stealable honey, prevent duplicate loot on death, retry, disconnect/rejoin or save restore. Exact pot counts, final required gate, and reward visual still owner decision; do not award or hardcode now. Town dungeons are separate from Tarot and capture; existing Honey Bog GoldenPagoda is the owner-proposed first entrance with doors closed, no new dungeon build. Use ordinary local puzzles/mini-bosses and possible outfit rewards as design slate after owner approval, not current boss seals or capture mechanics. See existing shared dungeon slate and owner notes.

## New scoped QA
`godot --headless --path . --script res://tests/alternate_dimension_location_registry_qa.gd`: exact workbook order/labels, category separation, source catalog, five rig imports plus device, source owner script identity, existing checkpoint references, fail-closed fake level, immutable value-only data. No full world load or release. New portal locations, physical access at future selected coordinates, active capture/LAN gameplay and quest rewards remain unimplemented.

Actual scoped retakes on current source: location registry **176/176**, existing Moldfang mansion battle **27/27**, existing Medusa handoff **13/13**. All three final commands exited0 without warnings/errors/leaks; actual native 3 Tarot scenes, 5 capture rig scenes and equipped device loaded (only model readiness). Prior candidate-only assets not silently enrolled. No full Main world constructed in this pass.
