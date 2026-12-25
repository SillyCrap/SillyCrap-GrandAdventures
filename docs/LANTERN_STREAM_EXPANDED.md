# Lantern Town expanded physical stream scope (explicit gate)

Extends the audited source-only three-root candidate in BUILDING_STREAM_SCOPE.md with 12 additional ordinary names; base exact `scripts/world/lantern_town.gd` blob 8d72e8e8b935714b78b3c66d78a753e4b0e7c718. Only an authoritative host passing both `runtime_admission=true` and `expanded_admission=true` opts in to the additional roots. Without expanded option, prior three-root behavior is identical; ordinary callers remain stock. The host must cover actual movement/destination/initial pins before enabling, as documented. No full-world, exported proxy manifest or hardware proof is implied.

Actual authored region writer 3/3 and fresh reader 97/97 on Godot 4.8, with exact original 17-root placement/order/sockets/ties/levels and 76 actual yard decoration records. All 15 ordinary actual roots are eligible including the rolled workshop (walk_in true): LanternInn, NoodleHouse, BoozeShop, DumplingShop, MilkBar, MusicShop, HatShop, WeedShop, GloveShop, CanalHouse, LanternMaker, HillHouse1, HillTeahouse, HillHouse2, HillHouse3. WestGate and LanternPagoda remain normal full stock; Casey's separate dynamic Tavern, upper house, waterwheel/flume/decks and quest landmark are not enrolled. Source joining still strings-only, no bridge-gap reconstruction.

Each of the 15 starts with only the original Far mesh, no Near/body/doors while cold. Real WorldBudget preserves each skyline proxy. Each admits independently from exact local XYZ world swept body bounds, original Body registers target native space and original shape count; after admission each original near/far geometry/material/metadata/door/collider and native floor ray fingerprint matches its full original. 47 native actual interior/upper surface ray hits match across all selected owners; some are single storey. Exactly one full building pack read per admitted owner. Source writer logs actual owner-to-full-key map; final source/renderer profile must regenerate matching keys. Scope far proxy bytes 1,366,200 versus 17,086,361 corresponding full-pack bytes (compressed disk artifacts, not measured RAM/FPS). No GDScript errors, reader emitted only legacy cleanup ObjectDB warning, both exit0.

Reproduce exact source checkout with native imported resources and disposable `XDG_DATA_HOME`:

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --script res://tests/lantern_town_expanded_stream_qa.gd -- --building-bake-write --building-stream-proxy-write --building-stream-proxy-write-expanded
godot --headless --path . --script res://tests/lantern_town_expanded_stream_qa.gd -- --building-bake-read
```

Logs in `tools/qa/lantern_expanded_stream_scope/`. No binary packs pushed. Final package author should insist on exactly these 15 expected names, distinct exact keys/source context, and verify per-artifact checksum/source; use the verified `building_proxies/<full-key>.res` provider seam. The current one-way residency policy preserves live state and does not evict visited rooms. Full integrated host and physical device acceptance remain required before default activation.
