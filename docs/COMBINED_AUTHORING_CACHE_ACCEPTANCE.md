# Combined full native Main — six exact terrain caches + standard building assembly cache

**Developer opt-in proof; no production default, no new release.** Tested exact merged main 4b6cd1a0806861c6a1ffb00e954a0b682d2719dc, tree 01da3c0aed6cdaa0224ea1ba43927b25641ea1e8, Godot 4.8 stable 6b1d9928d. Original recovered source/assets/imported cache reused read-only. Current runtime source delta from tested 53c2eece verified by exact Git blob hashes (below); original project configuration unchanged. No shared source or import edits, no editor import, no full scene surrogate. Source contexts: region scripts SHA-256 4baac8cba52d5cccd59d8f890d3f6dc7b269626cc9963532305687972341ffbb (602 scripts), actual Lower source SHA-256 082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151. Building source+import identity SHA-256 c872a8c0e2ccab29226d8f79714b98350c97663e03d143962e8f35ed6bb70e51 in both actual writer and reader.

## Full acceptance (actual native assembled world)

Three sequential separate native processes, with identical pinned source and fresh separate XDG. The first captures actual 69 eligible standard building assemblies with six regional caches; the second reads those actual native packs; the third is ordinary baseline with both flags off. Immutable region and building files verified and hardlinked into new independent XDGs; writer's test-only reference copied. No terrain cache, save or settings carried over; all three logged new cold terrain cache written. Writer capture overhead is not an ordinary benchmark. All three are direct Main headless, fixed fps60, existing startup profile enabled; staged-title/stream flags off, no physical display/device/video rendering claim.

| Run | QA | Standard building cache | Exact regional geometry/scatter |
|---|---:|---|---|
| Actual capture writer | 57/57, exit0 | 69 real packs written, zero skips | 6/6 intended |
| Fresh opt-in reader | 61/61, exit0 | 69/69 disk hits, zero misses/skips/writes | 6/6 intended |
| Fresh ordinary baseline | 60/60, exit0 | zero cache reads/writes, 69 procedural entries | 0 off as configured |

**178/178 native assembled checks.** All 69 actual standard BuildingMaker.make immutable assembly records match writer, reader and ordinary baseline exactly: raw packed ArrayMesh surface contents including index/normal/custom data, native material semantic descriptors and normalized imported runtime material IDs, door leaf meshes and body/collision/route descriptors. All 67 actual building root local placement plus original order/socket/route/level/triangle metadata fingerprints also match; placement digest 1f51284f44297a24ad286a1694e5c25837829861da775212c4e9eb35c2288a42. Reference binary test-only SHA-256 143d015b82c1782347f1e6d8d8a2ed9ec0cbf7acb94e8d60272e9aaa183c5d9e; text reference included with audit logs. All 69 pack SHA-256 sidecars independently checked; same immutable artifacts consumed. Standard key count 69 and total in-memory BuildingMaker._kept keys 664; the other custom own/geometry keys are not persisted by this pilot. This is **not** a claim all world buildings, interiors or dynamic things have been pre-baked. Live doors, damage, geometry publication, quest state, materials, actor logic and effects retain normal constructors.

All six exact actual live Works owner roots LanternLand, JadeLand, BogLand, FarmLand, DockLand and StumpHome/Wood admitted geometry+scatter only in enabled runs; no other owners admitted. Both fresh actual P1/P2 wake inside hut, separate registered checkpoint pads, all **18 actual native route floor raycast coordinates identical** across capture, reader, and ordinary baseline. Actual original Lantern water level -0.55000001192093, Bog honey contact ["honey", -32.35], live river/lake topology preserved. Both actual two-ferry/four-stop network registrations, finite landings, and attached CloudDock/CloudIsland Harbor sound registration pass. These are real physical floor and registration checks, not a complete walked world or completed ferry ride. Existing opening story authentic-cast/presentation gate remains unavailable identically in all three. Zero game script errors; native dummy renderer/ObjectDB/RID cleanup warnings on exit are preserved in complete logs.

## Matched fresh process timing

| Native existing Main startup profile | Ordinary baseline | Six+building reader |
|---|---:|---:|
| Base paths/town extension | 1.729s | 1.829s |
| Cold old terrain heightfield/render cells | 5.466s | 5.941s |
| Lower world/farm/ridge/valley | 43.665s | 16.569s |
| High mountain/towns | 8.825s | 9.181s |
| Mansion/docks/club/mine | .802s | .770s |
| Gloom/honey/harbor/ferries | 4.467s | 2.942s |
| Final details/paths/camera collision | 5.691s | 3.852s |
| Mountain construction total | 70.645s | 41.085s |
| **Full direct Main ready** | **83.531s** | **53.444s** |

Observed **30.087s shorter (36.0%)** full direct Main, with 27.096s shorter grouped lower stage (~62.1%). This is one matched cold-cache-state process pair, not a promise across devices or repeat timing, and does not measure FPS. Writer capture Main ready 79.404s / mountain66.979s, not baseline. Engine static allocated bytes at final mountain stage ordinary 2,618,248,466 vs reader 2,624,903,557 (~6.7 MB higher), not peak RSS/VRAM/device memory. Writer folder regional source 36MB + independent packs36MB; standard building packs69MB (69 assets, no production binary committed). Additional source/texture shared-resource and exported-source manifest work plus rendered two-seat/Deck/Android validation required before default activation. Current proof remains debug opt-in, source/import fingerprint fails closed where unavailable. No low-quality substitute introduced.

## Reproduce in disposable source checkout

Generate six exact region packs as documented in earlier regional proofs (lantern, jade, bog, farm, dock, stump), with exact source and Lower digest, into writer XDG. Use actual same-source imports. Run the actual full capture, copy/hardlink immutable region_bakes, land_cell_packs, building_assembly_bakes_v3 and copy combined_building_reference.bin to each independent reader/baseline XDG. Do not copy prior save/terrain cache/settings. Use separate processes.

```sh
GAD_REGION_CACHE_PROOF=1 XDG_DATA_HOME="$WRITER" godot --headless --path . --fixed-fps 60 --script res://tests/combined_authoring_cache_full_qa.gd -- --startup-profile --skip-shader-warmup --expanded-regions --stump-region --building-bake-write
GAD_REGION_CACHE_PROOF=1 XDG_DATA_HOME="$READER" godot --headless --path . --fixed-fps 60 --script res://tests/combined_authoring_cache_full_qa.gd -- --startup-profile --skip-shader-warmup --expanded-regions --stump-region --building-bake-read
GAD_REGION_CACHE_PROOF=0 XDG_DATA_HOME="$BASELINE" godot --headless --path . --fixed-fps 60 --script res://tests/combined_authoring_cache_full_qa.gd -- --startup-profile --skip-shader-warmup --expanded-regions --stump-region
```

Actual source-pack SHA-256:
- Lantern d5894aaefe9321b55ce5a4ec0e4dd97e63e41e0d4301fd13f98ec50445d487f5
- Jade a3a263ebc2b016c632c7beb74a74f82d86dffd914646a3cb12bf93001bea8ac5
- Bog dfc7763ca733b1d5ec50d6e32fadcdec3b4a6ee2544362aa072bd5ca95577af2
- Farm d125c8f8cea7868f1700983063f1de4950885eb661dfe7a2e29d68dc7b7c77b7
- Dock f511c8c95b58e638b50e66ffbcc1fdb1b2a86a62075b209e6da12980d20adece
- Stump 8f4657fb338311cde9d0435d7e6931081abb3603e6abbc9eaae916ebb1a2fb45.

Runtime/authoring delta from exact previous full acceptance 53c2eece (base delta already documented in REGION_CACHE_FULL_MAIN_ACCEPTANCE.md):
- scripts/buildings/assembly_bake.gd d7c8f6f0b8cdb748212630822657a11f2f53f4
- scripts/buildings/building_maker.gd 812e5479a6b6b540d453afe3c1cdbeb5fb3e1c42
- scripts/buildings/pieces.gd 6f3311ec01c9bb248e1c66751bcab0f441363142
- scripts/land/high_prepared_generation.gd 250f6a809bf4bfe125b4db16987d0635e08c8fe9
- scripts/world/physical_destination_scope.gd e2e5e20247d339b5d668b40587967ae5f34e1371
- tools/land/region_bake_cache.gd 56ce50a29ce2557a29508cf2b2b87fcd3b9eb1a3.

Complete native logs, author output, actual verified pack textual manifest and test-only reference fingerprints in docs/qa/combined-authoring-cache-2026-12-25/. No binary generated world or building packs are committed.

