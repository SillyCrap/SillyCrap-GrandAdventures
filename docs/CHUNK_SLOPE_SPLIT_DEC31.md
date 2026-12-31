# Native independent slope payload partition

This is phase 6's data/decoder step, separate from physical admission. Original `assets/land/lower_slopes.res` and `high_mountain.res` are preserved. The author uses the real lower source and the existing `HighPreparedGeneration.prepare()` path (original open-land filtering and Bee-lantis cut, before the original platform/quality-specific Bee Bowl appended scatter). It publishes only standalone independently reopened native resources, never edits either source master and never overwrites an existing pack.

## Candidate format
- `index.res`: metadata only. Exact source SHA and dependency SHA, independent file hashes/lengths, original compact mesh ordinal/key and actual AABB, scatter spatial bucket/origin bounds and an exhaustive ordered `(kind, ordinal, instances)` census. Compact ordinals intentionally do not infer empty grid cells.
- `header.res`: exact `w,d,step,from,h,lies,maps,order,notes` and source metadata. All height queries and the original Works plan remain available without decoding any mesh or scatter rows. The high header retains actual mine-mouth/other original native notes, not an approximation.
- `mesh_XXXXX.res`: one independently verified original near/plain cell pair (~24 grid squares; exact vertex, index, LOD, format and collision faces).
- `scatter_XXXXX.res`: original scatter rows grouped by actual 48m spatial bucket. Original batches are indivisible, including any cross-bucket rows. Their original kind, ordinal, variant, packed buffer, transforms and snow values reassemble exactly. Origin bounds are discovery metadata only, not certified physical footprints.

`SlopeSplitReader` requires an expected independent index SHA, validates the source bytes and dependency fingerprints without ResourceLoader-decoding the whole source, validates each requested artifact before decoding, and uses a caller-bounded LRU (0–16 retained mesh/scatter payloads). The index supports interest-only queries. Callers receive independent row containers and packed scatter buffers; mesh objects are immutable source references. `release_all()` drops the reader's retained payloads, not resources the caller still owns.

All index authority flags are false. There is no change to the existing signed package, movement/arrival certificate, LowerSlopes/HighMountain gameplay caller or save state. Actual export admission must eventually use its independently signed index and payload allowlist, rather than attempting to trust a writable user directory or require raw `.gd` source bytes in an exported build. The new files do not silently activate physical streaming or resident eviction. Source bytes are still hashed from disk for this candidate, but not decoded by spatial reads.

## Godot 4.8 native results
| Source | Original meshes | Scatter cells / original instances | Header / index bytes | Whole-source compressed bytes | Exact reassembly |
|---|---:|---:|---:|---:|---:|
| Lower | 126 | 120 / 6,807 | 1,767,117 / 42,050 | 6,512,949 | 281/281 |
| Native prepared high | 338 | 322 / 20,931 | 5,291,445 / 114,131 | 23,271,251 | 696/696 |

Each independent pack was generated and every exact payload was read back. A separate native reader fixture reassembled all cells, original scatter and source headers, verified the actual Skin collision/LOD path, confirmed original runtime open-land filtering, proved the full original prepared-high component/draft identity, and rejected an altered file without decoding another cell. Both lazy-only fixtures passed 16/16. Original source certificates remain unapproved.

Separate isolated debug-native process measurements of Godot static allocated memory, relative to the process's own starting monitor value:
- Lower full source: +18,448,306 bytes; lazy header plus bounded two-entry cache ending in one mesh and one scatter: +10,915,878 bytes (~41% smaller allocation in this fixture).
- Prepared high full source: +54,474,023 bytes; corresponding lazy fixture: +25,036,782 bytes (~54% smaller allocation).
- The lazy fixtures read 1,984,760 and 5,513,368 compressed artifact bytes respectively, including intentionally repeated/evicted reads. These metrics do not count the independent raw source SHA scan and do not measure whole-game RSS, VRAM, Android operating-system memory, FPS or complete startup.

## Reproduce (dedicated disposable user profile; exact current source only)
```
godot --headless --path . --script res://tools/land/pack_slope_split.gd -- source=lower out=user://land_cell_packs/slope_split_lower
godot --headless --path . --script res://tools/land/pack_slope_split.gd -- source=high out=user://land_cell_packs/slope_split_high
godot --headless --path . --script res://tests/slope_split_qa.gd -- source=res://assets/land/lower_slopes.res out=user://land_cell_packs/slope_split_lower index_sha=<printed sha>
godot --headless --path . --script res://tests/slope_split_qa.gd -- source=user://slope-split-high.prepared-draft.res out=user://land_cell_packs/slope_split_high index_sha=<printed sha>
```
Optional `mode=baseline` or `mode=lazy` runs a separate memory comparison. Current measured source/index SHA: lower `0914942064a62a376e1c12e9cd4cc2e4337ed4821846ec7b1540769821c9471a` / `c8ec0f88031ed53671068409b95d76290aee2b9a4d1b087937a31772a619526f`; exact prepared-high `cb23b583eb04076a7c12d7d3ada084cf3d6db77b10dc9bf92d659fb9fb02f044` / `693a7f1028fdee7f07366c5da017d62076b98cf0aab7a773d18b409fc348c368`. Regenerate after source or generator changes; these are measured build artifacts, not static runtime authorization.

Next: an index-driven signed-package adapter must replace the actual eager full-file calls (not merely use the old CellStream node publisher). Compute and preserve exact scatter mesh-variant footprints, high Bee Bowl append and snow/route pins; integrate independently certified startup/destination admission for all five seats, camera/proximity interest and physical eviction. Validate local/LAN restore, fast travel, collisions, all route ownership and device memory before changing production export activation. Current unverified packages still use the original full source fallback.
