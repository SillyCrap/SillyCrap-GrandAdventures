# Native immutable cache packaging (desktop candidate)

Status: source integration and scoped native exactness proved; no production binary or generated asset committed, full final-version non-debug export verification required before publication.

## Why a separate export gate?

Normal development behavior remains unchanged unless the original explicit developer proof is selected. Native packaged release can automatically use the exact embedded manifest only if its compiled signature, real engine/platform/architecture/game version/profile, actual imported resource bytes, and every requested immutable payload match. User-writable caches cannot enable this. Missing/invalid packages, source mismatch, unsupported profiles and unmatched live procedural context use the original path. No raw source scan or cache writing occurs in the exported template. The package contains source-free terrain cell pairs, not duplicate master source resources or a new terrain model.

## Executed native evidence

Official Godot 4.8 stable (6b1d9928daae3867beddb1110a99468b4b09cf34), pinned non-debug Linux release template:
- An actual tiny exported project with exact real Lantern terrain and a live imported firewood material passed **34/34**, including native packed resource bytes, collision, original mesh arrays and external material identity. No-manifest fallback **1/1**, altered signed profile **1/1**, corrupted manifest/cell **4/4**. These are small native release-template proofs, not the final assembled game.
- In the actual game source integration, a fresh exported source-free data PCK mounted with original game code: native live Works **210/210** (20 cell near/plain pairs, 76,501 triangles, exact collisions/variants); wrong quality fallback **197/197**; seven real standard BuildingMaker assemblies **10/10**, 7 hits/0 misses/0 writes and no raw source scan. The final scoped tested scripts digest (before adding the smoke observer) is `39d0d44a0176baf087f3568414f0de2acff585c191f1ed40900aa11418a2adfc`. Native author stage covered **184** actual imported payloads, including transitive external texture dependencies. Author manifest SHA `5e493ec6f014882fb4264cbc843593a1b9610e554663d674fd4a3229ba5a47ee`; the previous 0.5.0 proof must not be reused for 0.5.1.
- Actual source-only original combined six-region and 69-building cold A/B is separately documented; 178/178 checks and 83.531s -> 53.444s in direct headless Main on the same source/profile. No physical machine FPS or first-launch packaged build timing claim yet.

## Packaging procedure (final frozen source only)

1. Freeze intended game version, exact source commit, selected profile and official native engine. Do not modify scripts or imported payloads after generation. Generate all six region master/pack pairs using the existing exact scoped author tools in dependency order. Generate actual standard assembly packs from one disposable full-game writer run. Keep master source copies outside shipped assets.
2. From source editor, use the standalone strict tool:
```sh
godot --headless --path . --script tools/land/prepare_shipped_cache.gd -- target=Linux lower_sha=082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151 source_commit=FINAL_40_HEX_COMMIT out=user://packaged_cache_stage/linux_release
```
The tool refuses stale/damaged source contexts, unsupported targets, missing source, incomplete import closure or overwrite of a previous stage. It records source/runtime/author tool identity and version. Repeat with target=Windows for a Windows package; selected imported payload bytes must match the real target export. Android currently unsupported by this generator and uses ordinary fallback.
3. Copy the successful immutable stage directory into **isolated** export project `assets/prebaked_cache/` (never modify a shared source/assets symlink). Native export preset explicitly includes its JSON and permits ordinary automatic resource export of the compiled signature and actual .res packs. No blanket tools or tests export. Expected final size approximately 105 MB of payload (36 MB regional cells +69 MB building resources), not yet measured in the final release.
4. Build with pinned platform release template. Native Linux executable must load its adjacent exported .pck; the release template does not permit `--main-pack`. Run actual game in a disposable XDG profile with `--headless -- --cache-release-smoke`. The explicit headless-only smoke observer runs after Main registration and reports exact automatic package admission, all six live Works, every standard building pack, 18 native ground rays, water and real passenger ferry registration. It does not activate or save an adventure. A separate ordinary no-manifest cold run provides comparison; physical seats, devices and visual/graphics checks remain necessary. Final released artifact identity/version/manifest/digest and actual smoke output must be recorded; do not claim release success from this preparation alone.

The smoke observer is newly added and parse-checked; its full actual packaged release execution is pending. No normal UI or gameplay behavior is changed by that optional flag.
