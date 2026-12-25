# Immutable building assembly bake pilot (opt-in only)

The recovered actual source world profile showed building construction, not already-optimized terrain caches, is a major startup cost. `BuildingMaker.make` was generating near/far geometry and authored doorway/collision descriptors for every unique seeded order each process. Existing memory reuse `_kept` only helped duplicate plans in the same process. This optional local disk bake stores the immutable assembly, not a scene or a replacement model.

## Measured on actual native authored plans

Godot 4.8, exact recovered 2ce4088 authored source/assets and original imported visual materials. Seven real plans (LanternInn, NoodleHouse, LanternPagoda, GoldenHall, PeachPagoda, GoldenPagoda, ToadstoolTeahouse), with the exact source ground-height and leg/foundation calculations used by Lantern/Jade/Bog builders. Three fresh native processes, same disposable user data. Time covers actual `BuildingMaker.make` calls; terrain planning and the rest of startup are excluded. This is not a whole-world, FPS, Steam Deck, or mobile result.

| Actual seven-building scope | Time | Checks |
|---|---:|---:|
| Procedural, normal default (no bake access) | 5.152s | 7/7 |
| Explicit offline bake writer | 6.319s | 15/15 |
| Fresh process, seven disk hits | 1.587s | 20/20 |

Read savings: 3.565s / 69.2% on this seven-building sample, including the one-time 1.228s exact dependency hash; subsequent six actual cached assemblies together ~0.156s (other first-call setup is included in the first 1.431s). Seven actual compressed native resource packs total 12,772,400 bytes including checksum sidecars. No GDScript errors; the original game autoload cleanup warnings at headless exit remain.

Actual exact native fingerprints compared near/far surface arrays (positions, normals, indices, UV, UV2, vertex colors, formats, primitive types), original material identities/source references, all dynamic door leaf meshes/hinges/area shape state, body collider transforms and Box/Convex shape geometry, complete authored placement, loose/interactive body metadata, root plan after actual `_one` annotates it, sockets, levels, route, typed ties, bore and triangle metadata. Imported source material instance ID labels are process-local; the cache resolves the original material of the actual source GLB and restores the current process's identity, not a replacement or baked shader duplicate. Native tests independently damage one house, swing one real door without changing its neighbor, and raycast an original physical body.

## Safety and boundaries

- Explicit `--building-bake-write` writes offline/native cache candidates; `--building-bake-read` consumes certified source-keyed disk entries. Neither is default. Writer only accesses its own user:// cache. No source or imported asset is replaced.
- Plans are the actual complete rolled dictionaries *before* expensive assembly (including terrain-dependent legs, seed, all geometry/quality choices). The post-construction authored order metadata is retained exactly. Cached node instantiation still uses the original `BuildingMaker._node`, positions/rots are always applied by the current real caller, and each body, door, light, damage/animation state is created fresh. The existing in-memory `_kept` behavior is preserved.
- Source signature hashes exact relevant building scripts, shader/weather source, project settings, original building-part and kit assets, import config and actual imported payloads plus exact Godot version. Registry identity includes ordered real piece choices, callable source/method and value-only bound args. Unknown dynamic callbacks, un-fingerprinted asset paths, arbitrary scenes, custom Material finishes, non-value plans or material descriptors intentionally fall back. Explicit quality profile flags are included. Any source/context change invalidates the corresponding packs conservatively.
- A checksum covers the compressed resource; malformed/stale/missing pack or material rebind failure returns to original procedural generation. Pure value metadata is stored as native Variant bytes, preserving ordered/typed containers, and immutable meshes carry no cached live material instances. File and checksum replacement are staged using temporary files. This guards accidental corruption, not an adversarial local filesystem; do not accept untrusted bake resources.
- The pilot is an authored-source/local proof, not a shipped package-loading manifest. Source files/import payloads must be available for its strict fingerprint. Exported PCKs without those files fail closed. Full distribution requires a separately certified packaged source/build manifest and desktop/mobile/renderer checks.
- `BuildingMaker.own` arbitrary callbacks, frog-specific custom builders, separately authored imported building scenes, runtime placement decisions, hydrology, quest/collision authority, and arbitrary interactive objects are not persisted by this pilot. Do not flatten or reuse their mutable state. Building parts rendered through immutable eligible seeded `BuildingMaker.make` output only.

## Reproduce in a current imported native checkout

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --script res://tests/building_assembly_bake_qa.gd -- --qa-reference
godot --headless --path . --script res://tests/building_assembly_bake_qa.gd -- --building-bake-write
godot --headless --path . --script res://tests/building_assembly_bake_qa.gd -- --building-bake-read
```

The exact produced logs are retained under `tools/qa/building_assembly_scope/`. For future whole-world offline generation, use the actual original world builder with `--building-bake-write`, then test `--building-bake-read` in a separate disposable data environment containing only copied building bake packs (not terrain cache); run actual full-world route/dynamic and rendered device QA. Do not report this scope's speedup as the full game or activate by default until that integration is validated.
