# Retail quality wave 19: Hero's Medal for Trying and Ring for Seconds Dinner Bell

Two new original neck-slot cosmetics bring the catalogue to 83, from 81;
the previous 81 IDs, order, labels, assets, prices and fits are unchanged.
Both under-served characters now have five cosmetics apiece. No changes to
gameplay, animation, world, vendor identity, stock quantities, or protocol.

- Super Slug: Hero's Medal for Trying, neck, 3 gold at Copper Nose,
  Wind-Bell Fortress, chest fit (-.015,.57,.275).
- Chef: Ring for Seconds Dinner Bell, neck, 3 gold at Noodles,
  Lantern Town, chest fit (.175,.435,.205).

Actual source proves sellers: Wind-Bell Fortress CENTER (-72,79,-486), Copper
Nose's existing first routine stop local(34,1.8), sell market_bells, with Cloud
Cream Mei scenic and redirected to Copper Nose. Lantern Yard's noodles stall
(10.4,-5.5), 306 degrees, actual seller horizontal offset .95; Folk creates
Noodles as the real keeper and marks Honey Fern scenic. Replay builder asserts
those exact source literals and uses their horizontal anchors in the scoped
fixture; fixture Y is a test height, not a terrain sample.

Both separate art-worker reviews use the actual character models, weighted
bones, original pose motion and actual CosmeticWearable.mount(), with the
previously released waist accessory simultaneously fitted in the captures.
Combined fixture uses exact current Wardrobe, ShopStock, site registry, Bog
registry and verbatim Folk.restore_shop_stock body. Actor and wallet adapters
and representative actual ordinary stock keys; no entire world or actual
NPC physics, full wallet, ENet, physical-device or map census claim.

66/66 Godot 4.8 scoped native assertions passed, exit zero, no runtime
errors/warnings (final exact asset rebuild):
- original 81 rows unchanged, 83 total unique catalogue/stock, 5 distinct
  character items, actual vendor identity/region, both final GLBs imported
  and instantiated;
- actual purchases 3g each, owner- and character-denied invalid requests,
  hidden/absent/out-of-range seller denied, insufficient gold transactional,
  permanent ownership per original contract; free equip/remove;
- both new neck items independently coexist with previously purchased waist
  pieces, reciprocal removal/re-equip is free and leaves the other item worn;
- current-character private projections, same-build validation, duplicate
  slot/opposite-character visual filtering; older builds reject incompatible
  projections, no mixed-build interoperability claim;
- save/restore owned and co-equipped, previous 81-item save migration adds
  only new unowned items; prior quantities/active theft deadlines stay;
- alias whole-shop theft inherited for new SKU (both new locations tested),
  unrelated other location open, genuine old ordinary goods/maps stock and
  restock unchanged;
- no mutation from guest/local puppet/cutscene.

Final imported assets:
- New `slug_wind_bell_try_medal.glb` 04812470ad0a151119d926a48512d09e856f5c79.
- New `chef_lantern_dinner_bell.glb` fba6e6fd4d4fd899c83dac3f4c06871d346e1a67.
- Prior `slug_cloud_dock_emergency_milk_flask.glb` 7ac326716ce1b6241091bb3745e2eb234af46e26.
- Prior `chef_lantern_pass_spice_rack.glb` ffc51fc035c66d36d1a7d366130647defeb7ad4e.

Replay:
```sh
python tools/review/retail_quality_wave19/rebuild_scope.py . /tmp/wave19
cd /tmp/wave19
export XDG_DATA_HOME="$PWD/xdg/data" XDG_CONFIG_HOME="$PWD/xdg/config" XDG_CACHE_HOME="$PWD/xdg/cache"
godot --headless --path . --editor --import --quit
godot --headless --path . -s res://review/wardrobe_scope.gd
```
The replay reconstructs the exact old 81-item catalog digest after removing
only additive rows/IDs. Actual main source preimages:
- cosmetic_wardrobe.gd 65cfa97b78be7eb798d70b883f4fbe71c68d71e0
- cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- shop_stock.gd 14462ee3fde04b1f193f539ad12399951453f0db
- shop_site_registry.gd be846a1a2e4da8626ab9ed2a7130c88e49cac047
- bog_retail_sites.gd 89c3c74585a6ffa87330d83c655b2070da31a0bf
- folk.gd e53f7a2caf925ae1882cdc5fca6035f373ad8ffb
- save_game.gd 35276876b5f2c376d3648b17fe51b48ab837b71f
- net_coop.gd 939e01155e08a366b8e54c57d1abd057d5497841
- wind_bell_fortress.gd e0ef97fcf9c7408eca5ea9aebd868d3460c6882f
- world/lantern_yard.gd c552228e14cf60358dc682f954065300b837a4dd

Existing unreleased protocol14 remains; no new wire shape.
