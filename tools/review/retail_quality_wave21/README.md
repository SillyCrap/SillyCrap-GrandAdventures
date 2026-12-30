# Retail quality wave 21: Retired Champion's Corner Towel and Emergency Fishing Float Cuff

Two new distinct cosmetics bring the catalogue to 87 from 85. All former
85 IDs, order, labels, assets, prices and fits preserved; both characters
now have seven each. No change to combat, physics, world, animation,
seller identity, stock or ownership logic.

- Belton: Retired Champion's Corner Towel, neck, 3 gold at Jade Valley
  Mittens McSpool BootShop. Native chest rest point (-.080,.64,.285).
- Ralph: Emergency Fishing Float Cuff, hands, 3 gold at Cloud Dock Pipkin
  Chandlery. Independent native original hand/arm fit.

Exact authored vendor/region source (native high_lake_market_plan RELOCATED
and shop_site_registry). No new vendors. Scope uses exact current Wardrobe,
ShopStock, site registry, Bog registry and market plan plus verbatim
extracted production Folk.restore_shop_stock. Fixtures supply actor/wallet
adapters and representative existing authored ordinary stock, not full
Main, exact world NPC or physics. Real GLBs imported and instantiated;
previous independent native fitted accessories loaded to prove free slot
toggles. Separate art reviews use the actual original weighted native
models/poses and current visual resources. No full campaign, network session,
physical device, world survey or performance claim.

Checks cover:
- all original 85 exactly unchanged; 87 unique catalog/stock rows; seven
  cosmetics per hero; actual registered vendor/region, true new GLB geometry;
- paid purchase 3g each; depleted gold restores stock, incorrect character,
  unavailable/distant seller and invalid wallet owner rejected, no duplicate
  purchase, other seats remain private;
- new independent slot retains existing equipment, free reciprocal removal
  and re-equip of previous pieces; actual same-build private view validation;
  no cross-version interoperability claim;
- exact old save ownership/slot plural fit, new items default unowned, old
  stock migration adds only new keys and retains outstanding whole-shop
  theft time, alias closure, ordinary map restock, unaffected separate
  location, guest/puppet/cutscene mutation blocked.

Replay:
```sh
python tools/review/retail_quality_wave21/rebuild_scope.py . /tmp/wave21
cd /tmp/wave21
export XDG_DATA_HOME="$PWD/xdg/data" XDG_CONFIG_HOME="$PWD/xdg/config" XDG_CACHE_HOME="$PWD/xdg/cache"
godot --headless --path . --editor --import --quit
godot --headless --path . -s res://review/wardrobe_scope.gd
```
Source preimages checked current main:
- cosmetic_wardrobe.gd f9617baff0067c4bbbc996910dddf294e1980a80
- cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- shop_stock.gd 14462ee3fde04b1f193f539ad12399951453f0db
- shop_site_registry.gd be846a1a2e4da8626ab9ed2a7130c88e49cac047
- bog_retail_sites.gd 89c3c74585a6ffa87330d83c655b2070da31a0bf
- high_lake_market_plan.gd b645d57c81b17f2206a1d839ed4cd2c1e44aa33d
- folk.gd e53f7a2caf925ae1882cdc5fca6035f373ad8ffb
- save_game.gd 35276876b5f2c376d3648b17fe51b48ab837b71f
- net_coop.gd 939e01155e08a366b8e54c57d1abd057d5497841
Same current unreleased protocol14; wire shape unchanged.

Final frozen clean native rebuild: 72/72 assertions PASS, exit 0, no
errors/warnings. Both final new GLBs and five actual previous fitted GLBs:
- Belton towel ce7aeae53c28c166f6f6cb346f365513e103f4cb, chest (-.080,.64,.285).
- Ralph cuff b7379f35bdc4b8079ec422a2b3cf798e8581fc36, wrist.L (-.300,.645,.110).
- Belton previous champion buckle f90eea42f5dc01a09c34ffcd4355382337076cbc.
- Belton previous mud mitt left 5547ba339efaf2a2c9ef918202588c9e9ab4e5ee.
- Belton previous mud mitt right ee9115156d6fd8236e8f8be2d1819ed719270a6f.
- Ralph previous pond watch 9ad22f982019b1be07a474b6f42fc429ccd4db85.
- Ralph previous doughnut belt 7d5aad984f58e8ddb0bac35d37f60faa956f37fc.

Exact prior 85-row source recreated byte-for-byte. Actual separate native
art checks Belton 31/31 with real current coat/hide, independent mitts and
original boxing clips; Ralph 18/18 with actual eight original actions,
prior watch/float belt concurrent, gesture finger and pocket wrist clear.
Targeted canonical names check passed.
