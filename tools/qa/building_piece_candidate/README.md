# Archived deterministic piece bake candidate — not runtime code

Default off, not merged into the v0.5.1 runtime. The standard building cache is validated and the current package source must remain stable. Adding this patch changes the source fingerprint of all standard building packs and broader regional packs; regenerate from the final source and revalidate before considering enabling it. A scoped incremental gain of about 0.31s does not justify invalidating the proven package ahead of hardware tests.

Base exact building source blobs: `scripts/buildings/building_maker.gd` 812e5479a6b6b540d453afe3c1cdbeb5fb3e1c42, `scripts/buildings/assembly_bake.gd` d7c8f6f0f0b8cdb748212630822657a11f2f53f4. Run only in an isolated matching checkout. Apply `git apply tools/qa/building_piece_candidate/piece_only.patch`, copy the archived test to `tests/building_piece_bake_qa.gd`, then run with Godot 4.8 and an imported source checkout:

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --script res://tests/building_piece_bake_qa.gd -- --qa-reference
godot --headless --path . --script res://tests/building_piece_bake_qa.gd -- --building-bake-write --building-piece-bake
godot --headless --path . --script res://tests/building_piece_bake_qa.gd -- --building-bake-read --building-piece-bake
```

Scope: 31 actual authored variants from Lantern yard, Alf farm/backyard, the exact farm crop dimensions and allowed seeds, and Cloud Dock including imported crab traps/rope/lobster pots/stove and stone lanterns. Geometry arrays, UV/UV2, indices, surface material identities, source collision descriptors, door descriptors (where present), body state and independent instances compared exactly. Placement in the scoped fixture is a deterministic X/Z/yaw stamp, not actual full-world ground certification. Native ray against actual body, isolated damage material, arbitrary own callback bypass, distinct dimensions/effective look key checks also pass. The 31 samples contain no claimed actual town door-animation coverage; standard-building native door tests remain separate.

Procedural 5/5, 1.942554s; write 39/39, 31 packs in 3.661644s including 1.649272s source fingerprint; fresh read 39/39, 31 hits/0 misses, 2.696815s including 1.064816s source fingerprint (net 1.631999s once already hashed by the standard cache). ~2MiB pack data. Writer emitted cleanup-time Godot resource-use warnings but no script errors, no reader/default warning. No full world, graphical, export or device claim. The original in-memory reuse and fresh physical shape/door/light construction remain unchanged. Exact immutable descriptor schema and source/registry guards reused; optional per-piece key includes slot/name/size, plan (incl seed), effective look, platform detail. Unknown registry callbacks, custom finishes, missing/invalid checksum or source key fail closed through existing cache machinery. Arbitrary own closures are never persisted. No PCK packaging claim.

Actual source static callsite audit: 15 standard make sites across 11 scripts, 14 piece sites across 9, 84 arbitrary own sites across 33, nine fence sites across five. Counts exclude comments but loops mean runtime counts differ. Further work should profile actual cold per-family cost, not assume 664 runtime retained keys all safe or worthwhile. Explicitly audit static callback source and bound data for high-cost pure own families; no hydrology, door state, quest state, arbitrary closure or generic node snapshot cache. Preserve current runtime and verified shipped packs until measurable need.
