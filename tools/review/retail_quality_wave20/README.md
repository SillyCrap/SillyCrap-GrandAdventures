# Retail quality wave 20: Backup Flight Anklets and Kitchen Crash Clogs
Strictly additive two feet-slot cosmetics bring the catalogue to 85 from 83.
All original 83 IDs and order, labels, assets, prices and fits are unchanged.
Both characters now have six cosmetics, including three distinct optional
waist/neck/feet gear choices which can coexist. No gameplay, rig, world,
stock, seller, protocol or ownership logic changes.

- Super Slug: Hero's Backup Flight Anklets, feet, 3 gold, Pipkin (Cloud Dock
  Chandlery), two actual independently fitted left and right foot GLBs.
- Chef: Kitchen Crash Clogs, feet, 3 gold, Mittens McSpool (Jade Valley
  BootShop), separate asymmetric actual left/right foot GLBs.

Actual authored vendor positions/region from native exact high_lake_market_plan
RELOCATED and actual shop_site_registry. No new vendors. Combined fixture
uses exact Wardrobe, ShopStock, shop registry, Bog registry, authored market
plan and verbatim extracted Folk.restore_shop_stock body. Actor and wallet
adapters and representative original merchandise keys, not full Main
simulation. Four new paired GLBs are imported, instantiated and checked for
real geometry; both prior neck and waist real GLBs available for independent
free toggle. Separate art reviews cover actual native weighted hero poses
and concurrent previous neck + waist accessories. No full campaign, real
ENet, physical device, actual NPC simulation or map survey claim.

74/74 Godot 4.8 native assertions, exit zero, no runtime errors/warnings:
- original 83 unchanged; 85 catalog/stock; 6 entries each; 2 actual foot GLBs
  each, independent foot bone descriptor; genuine active seller & region;
- purchases 3g each; absent/hidden/distant seller denied; wrong character,
  wrong wallet owner, insufficient gold transactional; no duplicate debit;
- independent co-equipped waist, neck, feet by owner; reciprocal remove/
  re-equip retains other slots; other seats' ownership private; same-build
  projection validation, filtering duplicate/opposite-character visual IDs;
- value save/restore; old 83-entry ownership untouched, new items unowned,
  prior neck and waist preserved; previous stock quantities and theft
  deadline survive migration; new SKUs stocked but closed if entire actual
  store closed. Other location remains open; original maps restock;
  new paired gear participates in existing ordinary whole-shop closure;
- no local guest, puppet or cutscene changes.

Replay:
```sh
python tools/review/retail_quality_wave20/rebuild_scope.py . /tmp/wave20
cd /tmp/wave20
export XDG_DATA_HOME="$PWD/xdg/data" XDG_CONFIG_HOME="$PWD/xdg/config" XDG_CACHE_HOME="$PWD/xdg/cache"
godot --headless --path . --editor --import --quit
godot --headless --path . -s res://review/wardrobe_scope.gd
```
Source preimages verified current main:
- cosmetic_wardrobe.gd 85ed5af2d64e5e14b4bcdd5275b9ebe459ddaed5
- cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- shop_stock.gd 14462ee3fde04b1f193f539ad12399951453f0db
- shop_site_registry.gd be846a1a2e4da8626ab9ed2a7130c88e49cac047
- bog_retail_sites.gd 89c3c74585a6ffa87330d83c655b2070da31a0bf
- high_lake_market_plan.gd b645d57c81b17f2206a1d839ed4cd2c1e44aa33d
- folk.gd e53f7a2caf925ae1882cdc5fca6035f373ad8ffb
- save_game.gd 35276876b5f2c376d3648b17fe51b48ab837b71f
- net_coop.gd 939e01155e08a366b8e54c57d1abd057d5497841
Current unreleased same-build protocol14 retained. Exact old/new projection
counts mean older catalogues will reject incompatible views, not a claim
of cross-build LAN interoperability. No new wire shape.

Final exact new assets imported in clean rebuild:
- Slug left anklet b7eaf47bf187b16bf854f577d669cbc4b48d93aa, foot.L (-.211,.091,.088).
- Slug right anklet 370b8875ad73d67a921505b3b2de419f2782a790, foot.R (.062,.095,.153).
- Chef left clog 184167c8951a51e57534fce85eed37ac76ff0b6d, foot.L (-.106,.040,.042).
- Chef right clog 99f0a98d05be24e73dfa2ab3a5392a240e690893, foot.R (.165,.040,-.025).
Prior exact art in the same fixture: Flask 7ac326716ce1b6241091bb3745e2eb234af46e26,
Medal 04812470ad0a151119d926a48512d09e856f5c79,
Spice Rack ffc51fc035c66d36d1a7d366130647defeb7ad4e,
Dinner Bell fba6e6fd4d4fd899c83dac3f4c06871d346e1a67.
Old 83-row source recreated byte-exact digest. Separate actual hero native
art results: Slug 44/44, Chef 30/30, exposed original toes and positive
above-sole/ground clearance in sampled actual poses; prior accessories
concurrently fit in native visuals. Canonical names targeted checks passed.
