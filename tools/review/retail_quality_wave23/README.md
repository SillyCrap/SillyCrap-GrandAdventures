# Retail quality wave 23: Initial balanced wardrobe, 91 cosmetics

Two additive items complete an initial balanced 13-character
wardrobe, exactly seven items for each of Stiffles, Larry, Walter, Ralph,
Belton, Cheeks, Granny Ram, Alf, Casey, Gomez, Carl, Chef Whiskers and
Super Slug (13×7=91). All previous 89 IDs, order, complete catalog rows,
labels, fits, assets, prices and existing ownership are unchanged. This is
a capacity milestone, not a new game release.

- Super Slug: Hero's Victory Sweatband, hands, 3 gold, Mittens McSpool,
  Jade Valley BootShop. Actual free right forearm rest point (.149,.380,.253).
- Chef: Chef's Emergency Takeout Pack, back, 3 gold, Noodles, Lantern Town.
  Actual chest rest point (.055,.470,-.185), alternative to the existing
  Soup Crock, prior ownership retained.

Existing authentic regional seller evidence: native High Lake Market Plan's
actual relocated Mittens seller/customer positions and region; original
Lantern Yard noodles stall (10.4,-5.5) angle306, actual horizontal seller
offset .95m, and Folk creates Noodles as active keeper while Honey Fern is
scenic. Replay asserts source and uses actual horizontal position; fixture
Lantern height is a test height, not a world terrain sample.

Combined fixture uses exact current Wardrobe, ShopStock, site registry,
Bog registry, native market plan and verbatim extracted production
Folk.restore_shop_stock. Actor/wallet adapters and selected real ordinary
merchandise keys only, no native Main/terrain/Npc simulation.
Both actual new GLBs imported and instantiated; nine prior actual released
GLBs included for independent three prior equipment slots. Separate art
checks used actual weighted original hero rigs and motion with all three
prior slots co-equipped. This is a scoped native regression and visual
review, not a full campaign, real ENet, physical device, or performance test.

Final clean actual frozen native rebuild: **92/92 PASS**, exit 0, no errors or
warnings. Checks cover:
- 91 unique catalogue/stock rows, all 89 originals exactly unchanged, actual
  explicit 13 hero IDs and seven cosmetics each; valid registered sellers,
  regions and true native imported new assets.
- each actual 3g purchase, wrong character/owner/counter, insufficient
  gold/reservation, ownership, no duplicate charge, other seats private;
- four independent slots per character (waist, neck, feet, and either hands or back); reciprocal
  free removal and re-equip previous gear or new item preserves all other
  slots; same-build view validation and duplicate/opposite-character filter;
- private save/restore with all four equipped; old 89-item saves preserve
  ownership and existing fit, no new default ownership; Chef old back-slot
  Soup Crock and new takeout pack alternate freely without charge, other
  three slots stay equipped and prior permanent ownership remains.
- exact production old-ledger migration retains quantity and actual outstanding
  shop theft deadline; new merchandise initially stocked but unavailable
  if actual Jade shop closed; other Lantern location remains available;
  deadline reopens stock; new Chef pack participates in entire Noodles/Honey
  Fern alias closure; ordinary goods/maps retain stock/restock behavior;
- guest, puppet and cutscene requests denied, no changed network shape.

Replay:
```sh
python tools/review/retail_quality_wave23/rebuild_scope.py . /tmp/wave23
cd /tmp/wave23
export XDG_DATA_HOME="$PWD/xdg/data" XDG_CONFIG_HOME="$PWD/xdg/config" XDG_CACHE_HOME="$PWD/xdg/cache"
godot --headless --path . --editor --import --quit
godot --headless --path . -s res://review/wardrobe_scope.gd
```
Exact current preimages:
- cosmetic_wardrobe.gd b40a09ca8ca4aa460a23ad06fa47ce04e4f8f164
- cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- shop_stock.gd 14462ee3fde04b1f193f539ad12399951453f0db
- shop_site_registry.gd be846a1a2e4da8626ab9ed2a7130c88e49cac047
- bog_retail_sites.gd 89c3c74585a6ffa87330d83c655b2070da31a0bf
- high_lake_market_plan.gd b645d57c81b17f2206a1d839ed4cd2c1e44aa33d
- folk.gd 5b77ca364d25b2b0ee1a449706e6e12ab7f9e3f9
- world/lantern_yard.gd c552228e14cf60358dc682f954065300b837a4dd
- save_game.gd 35276876b5f2c376d3648b17fe51b48ab837b71f
- net_coop.gd 939e01155e08a366b8e54c57d1abd057d5497841
Current unreleased same-build protocol14 unchanged. No mixed-build
interoperability claim; older character-ID lists reject changed projections.

Final exact new assets:
- Slug sweatband ba116f5cacd3cb0ebb05c257eb6466779d752ebf, forearm.R (.149,.380,.253).
- Chef emergency pack cff333306493dc2bbaf3eda80889320c83f69325, chest (.055,.470,-.185).
Prior exact art in final fixture:
- Slug flask 7ac326716ce1b6241091bb3745e2eb234af46e26; medal 04812470ad0a151119d926a48512d09e856f5c79.
- Slug anklets left b7eaf47bf187b16bf854f577d669cbc4b48d93aa, right 370b8875ad73d67a921505b3b2de419f2782a790.
- Chef rack ffc51fc035c66d36d1a7d366130647defeb7ad4e; dinner bell fba6e6fd4d4fd899c83dac3f4c06871d346e1a67.
- Chef clogs left 184167c8951a51e57534fce85eed37ac76ff0b6d, right 99f0a98d05be24e73dfa2ab3a5392a240e690893.
- Existing alternate Soup Crock 89744bbb16468b16b76ce7d27c620161d462182d.
Separate actual native visual art checks: Slug 25/25 including free wrist,
all previous slots, actual flex/dual-bank flight/milk swig; Chef 20/20
including actual Honey Slap and previous three slots, clear actual paw
joints. Final fixture reconstructs prior catalogue byte-for-byte from two
new IDs/rows removed. Targeted canonical names test passed. Only final
approved assets included in this fixture and stage.
