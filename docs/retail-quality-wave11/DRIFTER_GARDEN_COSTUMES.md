# Gomez and Granny Ram secondary costumes

Source candidate derived from exact current main `f613843edc0c50b89eb77346f7df870ca003b9db`. Existing 65 catalogue entries unchanged; new total 67. Existing physical retailers, gold only, selected character and personal permanent ownership. No base models, rig, animation, physics, movement, stats, collision, input, retailer placement, wearable helper, protocol or gameplay changes.

| ID | Hero | Existing retailer | Gold | Triangles |
|---|---|---|---:|---:|
| spires_gomez_drifter_mantle | Gomez | Juniper, The Spires | 4 | 2848 |
| jade_ram_garden_clogs | Granny Ram | Mittens McSpool, Jade Valley | 3 | 7584 total |

Gomez’s Drifter's Patchwork Shoulder Mantle is a short weathered pine-wool cape over the original trenchcoat, with contrasting hand-worked patches, rust border, darning details, leather shoulder fastening and brass clasp. Final shape follows the original torso more closely and ends above the tail. The attachment uses the native chest; rigid modeled drape, not simulated cloth. Original hat, coat, tail, hands and whiskers preserved.

Granny's Lacquered Garden Clogs are paired open-bottom dark-blue lacquer shells with carved cherrywood rim and individually modeled little flowers. Mounts use the actual asymmetric hoof bones, not inferred foot names. Native rest-pose cosmetic minima are 0.01000059675425 m and 0.01000056322664 m above the original foot minima at zero. Existing collision and ground contact remain unchanged. Original cane/chimes, scarf and spectacles retained. Final design shortened and darkened from the initial tall boot-like version, retaining a readable floral finish.

All modeled accessories use original 256px material-directed albedo/normal/roughness maps and documented reproducible Blender authoring script, with packed editable master files of named components, no third-party asset/license requirement. Each imported wearable is one multi-material mesh, no collision objects.

Current authentic Gomez GLB `078df06011b56dbcce0129ce4eaa53e37e9df506`, Granny Ram GLB `47159a19650cc963455e954a9df3c7226a11f925`, existing Granny cane helper `10ab92749482ea16fc04f9f744b1b80d0f7d2353`; cane helper active in native review. Exact production retailer coordinates Juniper (-18.51491,106.3,-584.9559), Mittens McSpool (-115.1191,-31.26947,-51.9495), existing shop plan; no new seller.

14 genuine native Godot Compatibility captures sample rest/walk/run/air/act/special on actual current imported rigs. Images locally preserved and checksummed; actual fits, not concept art. Scoped sampled animation proof is not exhaustive clipping proof or full Pet gameplay.

45/45 local actual imported-model/wardrobe/stock/Game slice, 13/13 ENet host and 18/18 ENet guest on actual loopback transport and unmodified exact current protocol 8 authentication/wardrobe source functions. 32/32 map-only regression. Total 108/108. Real selected-hero offers, numbered wallet, owner-only debit/ownership, own permanent sold-out, free equip/remove, whole outlet theft closure and restoration, prior stock migration, and perishable maps intact. Existing Juniper market_slush alias whole physical outlet closure verified. Source slices and manifest validated by independent portable fixture builder.

Rebuild: `python tools/review/retail_quality_wave11/build_review.py NEW_OUTSIDE_DIR`; pinned canonical SHA256 input/templates checked. Import `godot --headless --path NEW_OUTSIDE_DIR --editor --import --quit`; local `godot --headless --path NEW_OUTSIDE_DIR res://tests/retail_quality_qa.tscn`; actual ENet host `godot --headless --path NEW_OUTSIDE_DIR res://tests/retail_enet_qa.tscn -- host 39294`, guest with `-- guest 39294`. Optional actual native capture `bash NEW_OUTSIDE_DIR/native_capture.sh OUT_DIR res://review/capture_fit.tscn`.
Full exact Main checkout unavailable; scope proof not full-world traversal, all-device, APK or release verification. No push/release.
