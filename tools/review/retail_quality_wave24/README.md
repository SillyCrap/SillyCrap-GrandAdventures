# Original purchasable attire, wave 24

Adds precisely two new SKUs, 93 total, eighth cosmetic for each of the title heroes. All 91 original catalogue IDs and rows are byte-for-byte/value unchanged. New garments are cosmetic, bone-fitted, separately purchasable for gold, no collision or combat changes.

- Stiffles: Trail Marshal's Lucky Puttees, hands slot, 3 gold at Mittens McSpool in Jade Valley. Two patterned textile wraps, paired upper foreleg fits, independent of original slippers and medallion.
- Larry: Shearling Flight Gaiters, feet slot, 3 gold at Pipkin, Cloud Dock. Two quilted teal canvas, ivory shearling and leather gaiters, foreleg only; rear exhaust and scoot untouched.

[Stiffles authoring and fit](../../../docs/retail-quality-wave24/STIFFLES_TRAIL_PUTTEES.md): native 44/44, 14/14 posed triangle-contact checks. [Larry authoring and fit](../../../docs/retail-quality-wave24/LARRY_FLIGHT_GAITERS.md): native 32/32. Original rigs and actual production wearable mount path; representative sampled poses, not full-game playthrough.

The final combined native test is 81/81 exit 0, exact original shop/catalogue scripts and verbatim Folk.restore_shop_stock, both new pairs imported as actual meshes. Covers all prior rows, selected-character private stock, correct seat/wallet, denied insufficient funds/remote/unowned/duplicate use, current save and all separate slots, legacy shop stock and whole-site theft/reopening, current view validation. Scoped actors and wallets, existing authored seller coordinates from HighLakeMarketPlan; no new vendor, changes to world, network protocol, stats, physical devices or release. Both peers must use the same new catalogue; older views fail validation.

Replay with Godot 4.8:
```sh
python tools/review/retail_quality_wave24/rebuild_scope.py . /tmp/wave24-review
cd /tmp/wave24-review
export XDG_DATA_HOME=$PWD/xdg/data XDG_CONFIG_HOME=$PWD/xdg/config XDG_CACHE_HOME=$PWD/xdg/cache
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://review/wardrobe_scope.gd
```
