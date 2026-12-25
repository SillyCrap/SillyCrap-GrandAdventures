# Three-region cache — exact assembled Main native acceptance

Candidate tested: **53c2eecef907ad3d34fb08620c78ab58dd11f5de**, tree c550f17565524e8a1143e7d0a8039322a53ff665. Godot 4.8 stable 6b1d9928d. Recovered 2ce40882b5ba6f0c3d908521e70dd3c6dbc523b6 source/assets/imports were the read-only base. Every changed runtime file between base and target was fetched at the pinned ref and local Git hashes compared (below). Original project.godot preserved. No editor import, no shared project writes, no game-side instrumentation, no production activation/release. Read-only imported cache/assets reused. Both full tests use identical direct real Main headless native scene, --fixed-fps 60 and existing --startup-profile; staged-title and chunk flags OFF in both. The test fixture is not a substitute world. This does not certify graphical/physical device startup or boot video presentation.

## Reproduction / controls

Generate each of the three exact region packs for this pinned checkout via pack_region.gd as described in REGION_BAKE_CACHE_PROOF.md / REGION_BAKE_CACHE_EXTENSION.md, in a disposable XDG directory. Actual combined script digest a49e123f965ca0791cf6c2cef25b384bd6615b3b4e185d10ff5cb6814ea9acda, 599 scripts. Exact lower source SHA-256 082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151. Authored scratch source hashes: Lantern ab798ce9a8760208ea54c1b8317ad8b637ee556463fa304e8f35047177eaaca5; Jade 07eb2a4e80fbdad554cad2c21fc2f61f73b1b0ff4ca51138b98481073a2d0e3b; Bog b4d87d061f51f1be79552956bb130c781fc49aec9b190dde48f3e7d460aa42ee. Exact same pack files copied to a distinct fresh baseline XDG; no previous terrain/save/settings state transferred. Both wrote a cold terrain cache. Run sequentially, no competing full world processes. An initial harness-only premature preload compile error was corrected to defer loading after project autoloads initialize, without changing actual game source.

```sh
GAD_REGION_CACHE_PROOF=1 XDG_DATA_HOME="$OPTIN" godot --headless --path . --fixed-fps 60 --script res://tests/region_cache_full_main_qa.gd -- --startup-profile --skip-shader-warmup
GAD_REGION_CACHE_PROOF=0 XDG_DATA_HOME="$BASELINE" godot --headless --path . --fixed-fps 60 --script res://tests/region_cache_full_main_qa.gd -- --startup-profile --skip-shader-warmup
```

Both **39/39 passed**, exit 0. Exact intended live Works nodes LanternLand/JadeLand/BogLand admitted geometry+scatter only in opt-in, no others; ordinary all-off. Actual fresh two-seat game wakes both heroes inside their hut with separate surveyed checkpoint pads. All nine live native physics floor probes across three regions matched coordinates **exactly** between A/B. Original three Lantern river lines, one Jade river, Bog lake retained; actual Lantern water query -0.55000001192093, actual honey contact ["honey", -32.35] at exact world sample. Both registered live passenger ferries with 4 finite stops, active Main ownership, and attached CloudDock/CloudIsland Harbor live sound registration. These are floor/registration probes, not a complete walked route or ride claim. Authentic opening cast/presentation gate remains unavailable in both; no new story activation. No game script errors in either; dummy renderer/ObjectDB/RID cleanup warnings occur equally on exit and are preserved in complete logs.

## Timings — one matching fresh process pair (not a speed guarantee)

| Existing real Main startup profile | ordinary | opt-in |
|---|---:|---:|
| Base/material paths | 2.079s | 1.622s |
| Cold terrain heightfield/render cells | 5.718s | 5.515s |
| Lower world (including all towns, farm, ridge, valley) | 45.338s | 43.507s |
| High mountain/towns | 9.239s | 9.672s |
| Mansion/docks/club/mine | 0.769s | 0.781s |
| Gloom/honey/ferries | 4.570s | 5.070s |
| Final details/paths/camera collision | 5.200s | 5.477s |
| Total mountain construction | 72.912s | 71.644s |
| Main ready including setup/registration | 86.682s | 86.238s |

Grouped lower-world difference 1.831s; overall only 0.444s. This single A/B pair has noise (including OS filesystem warm-up and separate unrelated stages); **do not claim a dramatic startup speedup**. Existing startup profile groups all lower areas, not individual town timings. Scoped cold Works probes in prior documentation isolate only geometry/scatter; no extrapolation to full Main. Memory just after mountain build 2,617,980,005 ordinary vs 2,618,883,192 engine static allocated bytes opt-in, not a device peak or VRAM measurement. Full repeated graphical/Deck/Android route and memory validation is still needed before any default change. Keep exact assets and no production pack activation.

Full logs: docs/qa/region-cache-full-2026-12-25/full-main-optin.log and full-main-baseline.log.

## Source delta manifest

- `scripts/far_rest.gd` — `c329f41fbe9fde38dc617165e3c1116bd87ddad4`
- `scripts/gloom_storm_particles.gd` — `04a2e0fbd26985779cb60ed11f52133f339773b1`
- `scripts/land/baked_stream_runtime.gd` — `0fc3e95c8815eea26452c876f61621934016a3a8`
- `scripts/land/long_fall.gd` — `dcf93a1c115ab4cc3e542303a2828613709218d0`
- `scripts/land/region_cache_runtime.gd` — `fc15d76a152bc52ec019d2842c205c6cd6d526d9`
- `scripts/land/works.gd` — `f81b8514e0ae85cce1629470c7b4879c88bfefe4`
- `scripts/main.gd` — `84cf494f5076ea1cad81177ce625d4d6eef69c04`
- `scripts/net_coop.gd` — `6660bc78b1df744fb9059aea69f90d8f35c03d86`
- `scripts/pause_menu.gd` — `3151bcb31a1bd366aa31c8b3ac0bd043ba3513fa`
- `scripts/props/dolphin_ferry.gd` — `9ff9cd834c5943bba6fa9079db280750db6be06a`
- `scripts/save_game.gd` — `acb558c1e409c52097363d41f246143ad523dee0`
- `scripts/startup_title_gate.gd` — `9c32a9a5f15c919ac945f7df0fc8d827e2db021f`
- `scripts/title_save_picker.gd` — `31033f7bf7d5e95133eb0b356e201e52dfb7dd43`
- `scripts/visual/decorative_particle_rest.gd` — `27ef97c129052e04509937da81532ebb8e314e8b`
- `scripts/world/dock_place.gd` — `4b4fbb8ad13aeccac760c90155a1a23d20878d3c`
- `scripts/world/sky_harbour.gd` — `e4e8c3ec2eca991fbf1785d4411a7169c52e54db`
- `tools/land/pack_region.gd` — `71d323d66eb9dd37fb255a5ccf18873a76295dce`
- `tools/land/region_bake_cache.gd` — `105826223c2774a4b27f49691079a74a7fc5fff2`
- `tools/land/region_cache_source.gd` — `5df6f0d60ba988ebb5d63e87ecf983e016ddd1ba`
- `tools/land/baked_cell_pack.gd` — `21018ca1bd2593902326a38fd6180496ce1f8eeb` (unchanged proof dependency, readback verified)

