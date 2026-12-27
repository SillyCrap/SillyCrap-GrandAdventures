# Dungeons, honey pots and outfit economy — proposed next content

Owner direction recorded Dec 26, 23:02–23:05 CST: more repeatable side quests, prepare distinct alternate-dimension beasts at authored locations, and add dungeons, honey pot progression and about 20 purchasable outfits per playable character. This document is a design slate only; it neither unlocks content nor changes balances, quests, capture-watch or Tarot progression.

## 1. Honey should remain precious

The Queen's cave is the source of honey. The existing 21 authored, finite collectible pots already have stable IDs, safe drop/Thief Cat custody and exactly-once persistence; keep those IDs, originals and resource economy. The proposal is to distinguish three related experiences rather than turn every honey jar into a generic key:

| Kind | Purpose | Handling |
| --- | --- | --- |
| Ordinary honey pot | Breakable/collectible honey resource, scattered or stored in believable locations | Existing finite pot identity; theft/drop is recoverable without duplication. No free refill disguised as a new finite pot. |
| Queen's missing pot | Visible, named story delivery or recovery tied to the bear incident and Queen's request | Specific story ownership/state, physical handoff to the Queen; not interchangeable with a random pickup. Exact required count remains owner decision. |
| Sealed dimensional honey pot | A rare completion reward for actual successful designated battles or major dungeon outcomes | Distinct reward flag granted once after validated victory; no auto-award for preview, activation or NPC presence. Keep Tarot card/reseal, capture-watch ownership and ordinary dungeon rewards separate. Exact endgame requirement and which encounters pay a sealed pot remain owner decisions. |

Honey is useful for existing healing/food/power-ups, ferry/shop trades and story. Small repeatable jobs should predominantly pay 1 or 2 gold, with 3–4 reserved for genuinely longer routes. No mandatory arbitrary grind gates: let the player explore, make optional purchases, and physically retrieve significant pots.

## 2. Five initial walk-in dungeon candidates

These are proposed side areas or entrances on existing authored routes, not new map pins or teleport shortcuts. Confirm the current native terrain, routes, collision and Claude's active claims before terrain work. Each has some scenery worth discovering, a way to exit before the boss, at least one local checkpoint, and a task that Stiffles or Larry can solve by swapping. Combat in towns remains special and scripted, not routine wandering packs. Dark dimensional Tarot locations remain distinct.

| Proposed dungeon | Place and puzzle | Finale/reward candidate |
| --- | --- | --- |
| The Lantern Cellar | Below the old lookout/market side, through a believable maintenance entrance. Rotate shutters and ring bells in their audible order; a shorter character can reach the innermost catch, the other can shift a heavy latch. | A trapped bell spirit and a released warm lantern chain; ordinary 2–4 gold and a shop outfit unlock, not a Tarot key. |
| The Honeyworks | A quiet brewing-side spur in Honey Bog, separate from the Queen cave/Tarot portal. Route honey through sluices to three sealed ceramic vessels; use two different physical heights and switchable routes. | Recover one misplaced story or dungeon pot only if the Queen's story authorizes it. A sticky slapstick escape, then a themed wardrobe item. |
| Jadeite Service Vault | A side branch of the walk-in mine, not across the main cart tracks. Fit jadeite lenses, use correctly lit accessible ledges and open the tool locker. | A rare miner-themed outfit pattern and modest gold; ordinary mining hazards, no unauthorized dimension boss. |
| The Wind-Bell Vault | An actual side room behind Wind-Bell Fortress. Listen to chimes; close exposed draft channels to reach the final bell. | Temporary storm hazard, then a checkpoint and a ceremonial outfit. |
| Frozen Mirror Annex | Frostbite Monastery side annex, with reflected light and a sliding partition. Use authentic Chinese-peril investigation clues only if Manor Man's story calls for them. | A distinct monastery-themed outfit and lore; preserve the mansion Tarot and Medusa chain unchanged. |

Production checklist: derive each entrance from current surveyed map and elevation; physical floors/walls and no unintended falls; tested return route both directions; avoid loading distant dungeon art/physics until approach; local state only, shared clock remains; host-authenticated LAN entry, progress, reward and respawn per legitimate seat. No handholding arrows; use existing physical maps, dialogue and ambiguous narrator size hints.

## 3. Playable outfit purchases

Target roughly **20 individual outfit entries per playable character** across 13 current playable characters, roughly 260 total. Not 260 simultaneously resident models. A coherent starter assortment should have 20 choices per character in the wardrobe catalogue over time, with staged production and verified purchases as assets become ready.

Suggested price bands (not final): everyday accessories/core looks 4–7 gold; regional sets 8–12 gold; elaborate or dungeon-restricted looks 14–18 gold after the relevant activity, as appropriate. Compare against 1–4 gold jobs and the 6-gold dolphin toll; no gameplay stats or ability locks attached to outfit prices unless the owner separately asks. Existing character base look always free. Optional dungeon rewards can unlock the ability to buy rather than grant everything for free. Keep stockout/recovery tied to Thief Cat's existing timed restock, no real-money purchases.

### Wardrobe concept list

Each row has 20 proposed, species-aware entries (use as an art direction slate, not an inventory promise). Prefer fitted layered pieces and distinctive props over recoloring the whole character. Protect original fur, face, body silhouette, permanent signature props, and movements. Outfit names are working names.

| Character | 20 proposed outfit entries |
| --- | --- |
| Stiffles | Cabin Snoozer; Snow Trail Scout; Lantern Courier; Mountain Cook; Bog Rainwrap; Jade Miner; Cloud Dock Traveler; Monastery Novice; Wind-Bell Keeper; Warm Hearth Vest; Festival Goat; Market Merchant; Royal Honey Guard; Winter Expedition; Stump Yard Carpenter; Alpine Bell Harness; Muddy Weekend; Golden Summit; Mirror Vault Scholar; Pirate Deckhand |
| Larry | Rump Racer; Cozy Scarf; Cloud Pilot; Trail Courier; Honey Taster; Bog Wader; Lantern Festive; Jade Prospecter; Mine Mechanic; Rope-Bridge Guide; Hot Cocoa Apron; Summit Explorer; Monastery Wanderer; Winter Camper; Market Parcel Pack; Alpine Sleigh Mate; Aviation Goggle Set; Orchard Harvester; Stormy Weather; Pirate Quartermaster |
| Carl | Milk Stall Apron; Pasture Satchel; Hay Farmer; Winter Herd; Jade Delivery Harness; Lantern Market Vest; Dairy Inspector; Cow Parade; Bog Boots; Workshop Cow; Alpine Trail Coat; Monastery Visitor; Blossom Festival; Copper Bell Coat; Snow Shoveler; Curd Taster; Dock Carrier; Mountain Picnic; Honeyworks Brewer; Royal Dairy |
| Belton | Amateur Boxer; Champion Robe; Training Wraps; Brassworks Mechanic; Stone-Carver Belt; Lantern Parade; Snow Patrol; Market Porter; Jade Miner; Mountain Trek; Ring Announcer; Festival Champion; Bog Brawler; Wind-Bell Guardian; Harbor Hauler; Club Night Jacket; Golden Belt; Winter Cornerman; Vault Challenger; World Tour |
| Alf | Busker Wrap; Farmhand Smock; Patchwork Poncho; Chill Snowcap; Golden Chord; Valley Folk; Flower Crown; Bog Wanderer; Festival Ribbon; Market Poet; Copper String; Mountain Pilgrim; Campfire Bard; Wind Chime Musician; Jade Folk Vest; Cloud Stage; Orchard Troubadour; Night Concert; Woven Monastery; Honey Festival |
| Casey | Rodeo Saddle; Stable Blanket; Trail Rider; Dock Hauler; Copper Cask; Lantern Caravan; Jadeite Runner; Winter Mane Wrap; Festival Sleigh; Boatyard Horse; Hayfield Foreman; Mountain Courier; Rustic Brewery; Raincoat; Mountain Ranger; Market Day Harness; Storm Tack; Summit Packhorse; Club Performer; Pirate Dray |
| Cheeks | Cadet Scarf; Drill Instructor; Snow Guard; Ridge Runner; Medal Parade; Lantern Watch; Winter Boot Camp; Jade Scout; Mountain Messenger; Flight Practice; Festival Band; Cloud Patrol; Workshop Foreman; Bog Recon; Harbor Marshal; Monastery Guard; Mountain Rescue; Dress Uniform; Veteran Campaign; Royal Honor Guard |
| Walter | Waddle Scarf; Flight Goggles; Snow Aviator; Dock Pilot; Mail Penguin; Lantern Market; Arctic Research; Jade Surveyor; Harbor Navigator; Cloud Rescue; Winter Sailor; Festival Tailcoat; Sky Courier; Snow Patrol; Frostbite Monk; Mountaineer; Gorge Dancer; Balloon Handler; Wind-Bell Messenger; Expedition Leader |
| Granny Ram | Everyday Knit; Storyteller Shawl; Lantern Granny; Chime Keeper; Market Tea Wrap; Snow Knitting; Bog Flower Basket; Jade Brooch; Harvest Shawl; Festival Earmuffs; Frostbite Pilgrim; Mountain Herbalist; Cloud Traveler; Woven Cape; Warm Cocoa Apron; Village Collector; Antique Appraiser; Bell Vault Elder; Golden Festival; Monastery Matron |
| Ralph | Bog Leaf Wrap; Pond Swimmer; Honey Lure Satchel; Tea-Shop Apron; Mud Skipper; Lantern Tourist; Warm Frog Scarf; Jade Fisher; Swamp Music; Toadstool Guide; Wet Weather Hood; Marsh Festival; Honeyworks Brewer; Mire Ranger; Dock Swimmer; Cloud Tourist; Garden Helper; Golden Lily Pad; Frog Formal; Bog Nightlife |
| Gomez | Wanderer's Scarf; Trail Wolf; Barrel Keeper; Lantern Lumberjack; Snow Hunter; Jade Prospector; Rain Hood; Gorge Guide; Market Porter; Wind-Bell Ranger; Frostbite Visitor; Campfire Cook; Copper Workshop; Dock Worker; Nightwatch; Mountain Ranger; Festival Coat; Cloud Expedition; High Ridge Scout; Golden Wanderer |
| Chef Whiskers | Bakery Apron; Soup Chef; Flour Hat; Lantern Street Cook; Honey Taster; Bog Tea Brewer; Jade Restaurant; Mountain Picnic; Snow Pastry; Market Fishmonger; Cozy Scarf; Wok Station; Festival Dumplings; Dockside Galley; Frostbite Tea Host; Orchard Jam Maker; Gold Spoon; Evening Service; Diner Master; Royal Chef |
| Super Slug | Plain Royal Cape; Cave Explorer; Jadeite Cape; Honey Milk Emblem; Soft Cloud Cloak; Tiny Courier Satchel; Lantern Festival; Bog Bubble; Mountain Scout; Waterfall Drop; Mine Foreman; Snowflake Cape; Royal Bee-latis; Golden Honey; Wind-Bell Ripple; Frostbite Pilgrim; Starry Night; Mirror Vault; Summit Halo; Pirate Flag Cape |

### Production and UI rules

- Original or authorized source only; per-species anchor groups (head/horns, chest/back, waist/hindquarters, scarf/tail, arms/wings/feet), not a generic humanoid template. Cloth needs clearance, skinning/weighting, proper motion and ragdoll behavior; future rig authoring follows the owner's native Blender workflow. Large bags, bells, scarves and props should move and settle playfully. Anime flair is in expressions, movement and effects, not re-styling models.
- Use one lightweight data catalogue with stable outfit ID, character model ID, region/shop, acquisition status, price, slot/anchor manifest, source and runtime path, material/mesh budgets; initial stock can rotate by actual vendor. Never instantiate all catalogue meshes; generate a wardrobe preview only for the selected entry, stream equipped art locally, release unneeded assets.
- Per-seat ownership and outfit ID saved with inventory; authenticated host wallet debits once, validation of roster/unlock/vendor proximity, guest applies only a host-acknowledged equipped cosmetic. Character switching retains its own previously equipped outfit with safe fallback to base model. No extra HUD, no button triggering gameplay during purchase modal.
- Stage first 2–3 outfit assets for selected cast per vendor rather than claim the entire slate finished. Actual preview/import, cloth joints/weight checks, original move compatibility/silhouette, device memory profile and LAN plus touch/controller menu tests required before adding more entries.

Next practical order: implement more small repeatable jobs to provide a healthy modest economy; prepare the authorized alternate-dimension locations separately; prototype one walk-in dungeon and one actual outfit shop transaction before mass asset production.

## Dec 27 approved starter and owner purchase-list rule
Owners of different players never share cosmetics. Each character has a separate cheap purchase list, visible only while the player has selected that character; switching characters switches the active inventory to their own purchases. Cosmetic only, no abilities or gameplay stat change. Thief Cat can empty the available item stock and the existing timed restock makes it available later. First real assets and transactions are the [Lantern Party Balloon, Cloud Courier Helmet and Bog Squeak Boots](COSMETIC_WARDROBE_STARTER.md), using actual existing sellers, original authored art, per-seat save/authority and verified local/LAN purchase/equip. This is three items, not all 260 proposed outfits. Continue in small character-specific sets with motion, visual fit, prices and local-first rendering evaluated; do not silently alter original hero rigs.


**Owner follow-up, Dec 27:** Garage Sale signs identify real wardrobe purchase locations; authentic Thief Cat wanted paper blows in crooked, sticks to the sale sign itself after a theft, and blows away on restock. Weathered sign uses actual high-quality textured wood grain and grooves. Keep signs non-obstructive. Shops should be spread across the world rather than many in each city; Owner corrected the earlier no-shop instruction: leave existing Honey Bog retail intact, with subtle atmosphere-matching signs instead of a bright Garage Sale board; no new bog shops. Existing architecture can remain for scenery and other functions; scout genuine regional purchase locations and preserve per-character inventory/shop stock and quests. [Current native sign integration](COSMETIC_GARAGE_SALE_SIGNS.md).
