# Regional cosmetics: Walter, Gomez, Granny Ram
Source-only candidate on exact main `e8c762c3006cdf73c883ab909c809bcd341f5625`. Three modeled optional cosmetic items with original material maps and editable packed source masters; no changes to hero rigs, original character models, animations, power-ups, input, collision, physics, stats, vendor placement, or protocol.

| ID | Selected character | Existing physical retailer | Price | Triangles | Materials |
|---|---|---|---:|---:|---:|
| spires_fish_pack | Walter | Juniper, The Spires | 2 gold | 4828 | 5 |
| lantern_pass_chestnut_tin | Gomez | Auntie Ginger, Lantern Pass | 3 gold | 5684 | 6 |
| wind_bell_porcelain_charm | Granny Ram | Copper Nose, Wind-Bell Fortress | 2 gold | 4384 | 5 |

Walter's humorous Flying Fish Lunch Tin: rolled brass seam, raised eye, gill and scale marks, modeled separate tail/fins and padded harness. Mounted to chest bone on the existing back contour; surface slope measured from exact GLB and corrected with 27° actual geometry group rotation. Gomez's copper chestnut warmer: thick modeled container, rolled rim, hinge and open copper lid, individually shaped roasted nuts with split shells, linen sling and small hook. Granny's small hollow ivory porcelain bell: painted cobalt mountain motifs, clapper, brass eye, sash tie and individual crimson tassel threads. It attaches to the rear side of her coat without replacing actual original cane or larger hand-held wind chime. New charms are decorative, no autonomous physics/audio claim.

Material maps from original deterministic 256px material-directed generator in Blender, no external image source/license dependency. Actual native albedo/normal/roughness textures; packed individual modeled original parts in .blend editable masters, ignored by Godot import. Each wearable exports as a single multi-material mesh and no bodies. Original character visual design and geometry are unchanged. 48 prior catalogue rows preserved; new count 51. Original one-retailer-per-location remains.

Authored exact retailer locations from high_lake_market_plan.gd: Juniper seller (-18.51491,106.3,-584.9559); Auntie Ginger seller (-76.2,68.99969,-402.3); Copper Nose original Wind-Bell relative stop (34,1.8), aliases Cloud Cream Mei. Actual retailer transforms are not changed. The instrumented board tests use these positions (Copper Nose local coordinate); no full terrain traversal claim.

Actual playable model blob IDs: Walter `walter_playable.glb` d4568de83155203250d6cc730553da597f6c8f9b; Gomez 078df06011b56dbcce0129ce4eaa53e37e9df506; Ram 47159a19650cc963455e954a9df3c7226a11f925; production `granny_cane_skin.gd` 10ab92749482ea16fc04f9f744b1b80d0f7d2353. Exact imports and Granny native helper used. 12 genuine Godot 4.8 Compatibility rest, walk, run capture images, actual model/attachment; two iterations corrected visible initial mounting problems.

Native scoped tests 55/55 local; 13/13 ENet host and 18/18 guest via unmodified exact current NetCoop protocol8/auth + wardrobe source methods; 32/32 map-only regression. Actual Game numbered wallet and exact Folk stock migration method slices verified by builder. Correct selected-character offer/private ownership, gold debit, duplicate refusal, free equip/remove, ordinary ownership persistence, entire alias location closed by theft, restock, consumable maps unchanged.

Rebuild: `python tools/review/retail_quality_wave3/build_review.py NEW_OUTSIDE_DIR`. It checks exact canonical SHA256 sources and templates; no nested production Godot project. Then `godot --headless --path NEW_OUTSIDE_DIR --editor --import --quit`; local scene `godot --headless --path NEW_OUTSIDE_DIR res://tests/retail_quality_qa.tscn`. ENet pair `godot --headless --path NEW_OUTSIDE_DIR res://tests/retail_enet_qa.tscn -- host 39278`, then guest with `-- guest 39278`. Native capture `bash NEW_OUTSIDE_DIR/native_capture.sh OUT_DIR res://review/capture_fit.tscn`.
No full Main source checkout available; full campaign inputs, placement/traversal, and device hardware gameplay remain unverified. No APK, release, or main push.
