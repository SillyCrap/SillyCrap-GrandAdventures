# Proposed automatic SPOM integration; not merged
Patch applies cleanly to the exact reviewed cloud source snapshot (git apply --check).
Root should rebase/apply against latest main rather than assuming snapshot matches.
Native helpers separately passed 389/389 six-family checks and 46/46 rock checks.
The initial local-uniform native-rock GPU fixture passed parent RTX4090 visual review;
global runtime binding is a separate integration and needs actual game validation.

* Global shader uniform `stiffles_spom_quality`: default 0 and updated from existing
Texture Detail (Standard=0, High=1, Ultra=2), existing material-light and device policy.
No extra UI setting, no per-frame scene traversal, applies to duplicates, all cameras.
* Forward+ non-handheld only; mobile/Compatibility/Steam Deck/light fallback unchanged.
* Mats.SNOWY: only exact six painted assets with real albedo/height/normal maps use
the same one cached no-discard POM shader (seam/roof/triplanar original projection).
Color/tint/normal/snow/climate/roughness values preserved; no terrain collision.
* Native land_rock: only named exposed stone families from Dress use no-discard
POM (crags, spires, boulders, bank stone, slab, stones, pebbles, cobbles);
snow-only family, foliage and other shaders unchanged. Actual closed rocks that
can collide do not receive silhouette clipping. Only explicit render-only
dungeon portal floating closed rock lumps use separate silhouette shader.
* Existing shaders are immutable and unmodified; no new mapped texture asset.
Separate no-discard and discard variants; no early-depth penalty for all materials.
* IMPORTANT: changes to Mats, Rocks, Dress, project settings may invalidate strict
terrain/structure source dependency/cache certificates. DO NOT bypass guards.
Recertify exact source/profile and packaging before release. If live source
cannot safely integrate all pieces yet, use the helpers and isolated GPU fixtures;
do not merge partial unknown state.

Check on actual game: Standard screenshot matches baseline and no far image change;
High/Ultra setting switches while paused, material quality Light forces global 0;
initial game load with saved High/Ultra, all active split view cameras; actual
Windows/Deck/Android, game scene timing, native collision and cache guard.
Do not claim integration validated until actual source and hardware checks pass.

## Stronger Ultra revision
Native crag ray max depth .22m (High unchanged .14m); Ultra max 20 steps,
limited lateral excursion, near/edge fade and stronger bare ridge clipping.
Painted material Ultra per-family depth: cobbles .057, planks .037, rock .22,
snow .023, tiles .072, timber .037 m; max physical travel and UV-repeat
bound; high/standard unchanged, all broad materials no discard.
Stronger matched isolated QA 38/38 native crag and 198/198 painted checks.
GPU/whole-world runtime of this stronger revision still pending.

## Exact source cache invalidation
- scripts/land/cache/region_cache_identity.gd dependency_paths recursively
  hashes EVERY scripts/land and scripts/buildings GDScript for all 8 regions:
  lantern, jade, bog, farm, dock, stump, pass, canyon. Rocks/Dress change all.
- scripts/land/slope_scatter_index.gd native_identity recursively hashes every
  scripts/land GDScript + Mats/HowFine; lower/high scatter footprint identity
  changes for full/mobile. Author actual footprints anew, never restamp.
- scripts/buildings/assembly_bake.gd hashes project.godot, build scripts, kit
  sources + actual native imports. Global shader project setting rekeys all
  assembly resources. Rebuild actual standard assembly inventory.
- Legacy Windows preview author hashes full runtime scripts and allows only
  narrow explicit infrastructure delta, explicitly excluding shader/geometry
  changes. Use actual same-source fully reviewed reference, not old preview.
- Full source certification: fresh isolated user roots and exact lower SHA,
  pack_region.gd / pack_region_mobile_reference.gd (all actually used region
  packs), actual --building-bake-write and standard_building_inventory,
  pack_slope_split/pack_slope_plain/slope_scatter_footprint_author (lower/high,
  full/mobile), actual combined main/native host route and acceptance draft,
  independent owner/report review then current prepare_shipped_cache.gd typed
  target package, export and positive/negative tests. Do not bypass any check.
  Existing cloud free space insufficient for full 3-platform recert.
