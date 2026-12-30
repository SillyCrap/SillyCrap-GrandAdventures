# Retail quality wave 18: emergency milk flask and pocket spice rack

This is a strictly additive catalogue wave. Two distinct cosmetics bring
the roster total to 81. Original 79 IDs, labels, assets, prices and fits are
preserved. Each under-served character (Super Slug, Chef) now has four.
No gameplay effects, world changes, price adjustments, protocol schema
changes, new seller copies or unrelated wardrobe alterations.

- Super Slug: Hero's Emergency Honey Milk Flask, waist, 4 gold, Pipkin,
  Cloud Dock Chandlery, native pelvis mount.
- Chef: Chef's Pocket Spice Rack, waist, 3 gold, Auntie Ginger,
  Lantern Pass Red stall, native hips mount.

The native art fit and visual evidence are documented separately by each
art worker. The combined regression uses exact current Wardrobe, ShopStock,
shop registry, Bog registry, and authored market plan, plus a verbatim
extraction of Folk.restore_shop_stock into an isolated fixture. Its actor
and wallet are small adapters (not the full Main/real Gold or Npc scene).
The fixture includes representative actual authored ordinary merchandise
keys, not the entire world's map/shop census. Real new GLBs are imported,
instantiated and checked for geometry. The new items use established
per-owner/per-character stock and ownership, exact same-build private
projection and visual validation. No real ENet session or full world
travel/device validation is claimed.

60/60 native assertions passed in Godot 4.8, exit 0, no runtime errors:
- exact old 79 unchanged; stable ordering and 81 unique stock/catalog rows;
- actual authenticated seller identity and authored customer locations;
- paid purchases, denied wrong character, absent/hidden/out-of-range counter,
  insufficient gold, duplicate purchase, free remove/re-equip;
- seat-private ownership and current-character stock projection, same-build
  wire-shaped validation, rejecting an old catalogue's incompatible
  projection; no cross-version interoperability claim;
- save ownership and fit round-trip, old items remain owned and only
  corresponding waist fit replaces; new items never auto-owned;
- exact older stock migration preserves previous quantity and active theft
  deadline. New merchandise initially stocked, but blocked while same
  physical location/alias is closed. Other locations unaffected; ordinary
  purchased maps still restock. No stock pacing or theft changes.

Replay (checkout of combined candidate with new art assets):
```sh
python tools/review/retail_quality_wave18/rebuild_scope.py . /tmp/wave18
cd /tmp/wave18
export XDG_DATA_HOME="$PWD/xdg/data" XDG_CONFIG_HOME="$PWD/xdg/config" XDG_CACHE_HOME="$PWD/xdg/cache"
godot --headless --path . --editor --import --quit
godot --headless --path . -s res://review/wardrobe_scope.gd
```

Source preimages verified on current main:
- cosmetic_wardrobe.gd 7d6ded88341bada138cac01c2f982db6efc28193
- cosmetic_wearable.gd 1475fd06b496f3a63362e6ec4c17bed16be26bf6
- shop_stock.gd 14462ee3fde04b1f193f539ad12399951453f0db
- shop_site_registry.gd be846a1a2e4da8626ab9ed2a7130c88e49cac047
- bog_retail_sites.gd 89c3c74585a6ffa87330d83c655b2070da31a0bf
- high_lake_market_plan.gd b645d57c81b17f2206a1d839ed4cd2c1e44aa33d
- folk.gd e53f7a2caf925ae1882cdc5fca6035f373ad8ffb
- save_game.gd 35276876b5f2c376d3648b17fe51b48ab837b71f
- net_coop.gd 939e01155e08a366b8e54c57d1abd057d5497841

Protocol 14 remains the current unreleased same-build protocol. Save migration
uses existing exact production code. No runtime code changes except the two
catalogue rows/IDs.

Final actual imported asset blobs (after Chef's clearance adjustment):
- `slug_cloud_dock_emergency_milk_flask.glb` 7ac326716ce1b6241091bb3745e2eb234af46e26;
  exact pelvis rest point (-.19,.36,.295).
- `chef_lantern_pass_spice_rack.glb` ffc51fc035c66d36d1a7d366130647defeb7ad4e;
  final hips rest point (.024,.272,.312), adjusted lower for forepaw clearance.

Final clean isolated rebuild imported these exact two GLBs, reproduced the
old 79-entry catalogue digest, passed 60/60 and exited zero. Targeted canonical
name check for both new labels, both vendors and both regions passed.
