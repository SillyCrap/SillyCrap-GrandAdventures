# Costume wave 25: animal-mecha attire

Owner asked for fun armor-themed costumes for Stiffles and Larry, referencing the feel of Zoids. Original decorative designs only, no new mechanics, statistics, weapons, franchise models, logos or character changes.

Two new back-slot purchases; 95 unique catalogue entries, nine for each title hero, seven for every other playable hero. All original 93 catalogue rows are unchanged.

- Stiffles: Storm-Ram Mech Barding, Copper Nose, Wind-Bell Fortress, 4 gold. Pair of fitted articulated shell sections, chest and hips. See [art and native fitting](../../../docs/retail-quality-wave25/STIFFLES_MECH_BARDING.md).
- Larry: Jadeite Sky Scout Barding, Pipkin, Cloud Dock, 4 gold. Segmented ceramic-metal armor mounted to the existing saddle, with vents and brackets; see [art and native fitting](../../../docs/retail-quality-wave25/LARRY_SKY_SCOUT_BARDING.md).

Native scoped fixture: 86/86 passes, exit 0. Actual imported new meshes, unchanged production Wardrobe, ShopStock, registry and verbatim Folk.restore_shop_stock. Copper Nose has real authored STAND x/z and .95m seller setback; fixture Y is a stand proxy, not an actual world traversal. Pipkin uses the authored relocation plan. For each seat, gold-only permanent purchase, correct player/character, whole-shop theft, save restore, switching between older back cosmetics and new armor for free, retention of other equipment, and valid private and visual views passed. No new world or combat logic, no full-world/device/physical LAN certification and no release. Both peers need the same catalog.

Replay with Godot 4.8:
```sh
python tools/review/retail_quality_wave25/rebuild_scope.py . /tmp/wave25-review
cd /tmp/wave25-review
export XDG_DATA_HOME=$PWD/xdg/data XDG_CONFIG_HOME=$PWD/xdg/config XDG_CACHE_HOME=$PWD/xdg/cache
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://review/wardrobe_scope.gd
```
