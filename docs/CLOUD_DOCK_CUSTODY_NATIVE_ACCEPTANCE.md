# Cloud Dock passenger boarding and police custody — native acceptance, 2026-12-25 UTC

## What actually ran

Godot 4.8 stable (`6b1d9928d`), headless, fixed 60 FPS, actual recovered full Main scene, real Stiffles and Larry as P1/P2. Fresh isolated game data; only the disposable terrain-height cache was reused for the ferry retest. The recovered source base was `2ce4088`; the retest overlaid the four exact ferry/test blobs published on main at `9a48ac9b`, not an assertion that every later main change was in this world. No fake terrain, imported model substitute, or jump-to-saddle teleport. The initial player placement was at the authored route start, with physical travel by real movement afterward. Neither run is proof on a rendered device or controller.

| Source | Git blob SHA |
|---|---|
| `scripts/main.gd` | `f5218f5ecda65e2155a85f2f3aa6e22f26e21913` |
| `scripts/world/sky_harbour.gd` | `86ed7de0acad0cf4458ef9321bf4a957ff7b4537` |
| `scripts/world/dock_place.gd` | `238f75f638d668f5fdbddbfbb55249f05ae7ba3b` |
| `scripts/passenger_dolphin_network.gd` | `b8ce372830d6da0f593b844dc3bebad92d25b574` |
| `scripts/props/dolphin_ferry.gd` (pre-fix) | `abc7413190a20a47c074b4519e168d76a7a48537` |
| `scripts/props/dolphin_ferry.gd` (corrected) | `9ff9cd834c5943bba6fa9079db280750db6be06a` |
| `tests/cloud_pedestrian_boarding_and_custody_main_qa.gd` | `7e5123a50695be938d0b5a343bfcccd9555f282b` |
| `tests/dolphin_cargo_nonpassenger_qa.gd` | `d14fb957c63e76691ef0f205b112cbf4b087f993` |
| `tests/dolphin_service_spacing_qa.gd` | `ca89ac11277e8bfc07c83bdd676c9ad930bf1f09` |
| `scripts/police_counter_service.gd` | `339a1e144fece4e947fa859815fc5a12c64c0ac3` |
| `scripts/two_spoons_station.gd` | `c98b4e88bb00bcd4931bca3412ce920c1cfa089b` |
| `scripts/snowy_ridge_outpost.gd` | `e9500161bf72c35906316407f5f2810c93da44ae` |

## Cloud Dock: 23/23 live checks, no failures

Original real Main run found a decorative freight dolphin falsely enabled as a passenger actor. Actual native reproduction verified Godot enables `_physics_process` on entering the tree even after the cargo caller disabled it before insertion; null-authority cargo then advertised BOARD, bobbed, and lost the authored yaw. The corrected freight-only ready guard and registered-authority boarding check fixed both live-parent and detached-parent construction, scoped 6/6. Registered legacy/circuit controls still advertised BOARD. Existing schedule test was strengthened to require a registered host and four actual stops for each boat; 36,000 manual native physics steps passed (491.6586 m minimum boat separation, 67.7207 m freight clearance; 38 m conservative threshold).

Actual full retest, `--skip-shader-warmup --skip-custody` (no `--hold-cloud`):

- Main ready 97.399 seconds; total wall 381.763 seconds, exit 0. All three actual decorative cargo actors non-passenger, real wayfinding and moving berth signal; four intentional east-wall ray hits outside the bridge corridor remain intact.
- Both heroes each completed 41 logged walking targets from mainland tie `(145.8,33.333,-72.18)` / `(143.5,33.39,-72.3)`, across both rebuilt bridges, around both floating islands, through pier corridor to the moving gangway `(297,37.31,-102.4)` plus live offset. Both remained on the actual moving floor.
- Normal service arrived, green actual signal, real skinned `fly` animation actively playing. Natural dwell at boarding 10.9833s; landing and saddle at y35.24268, bob y−2.067324. Both walked onto the actual `Saddle` collider, grounded without jump/interact, before automatic departure; both riders accepted/frozen by service, actual flight.
- Actual West Switchback landing target `(-198,84,-500)`; P1 `(-198,84.00013,-501.5295)`, P2 `(-198,84.00013,-498.4705)`, each independently grounded and released, no ride metadata left. Largest observed boat physics step 0.91161549m.
- Raw log: [`cloud-fixed-main.log`](qa/cloud-dock-custody-2026-12-25/cloud-fixed-main.log), SHA-256 `cbc660fc2cab3877afe0d07293e960bf6ea83f83559c6df05bbed721b0f2c654` (20,327 bytes), exact native stdout/stderr retained, including shutdown-only dummy-renderer allocation warnings/errors. No GDScript parse/runtime errors were present. Shutdown warnings remain a separate cleanup concern.

## Two Spoons / Snowy Ridge custody: 17/17 police-specific live checks

Earlier full baseline run (`--skip-shader-warmup --probe-custody-arc`), 95.853s Main startup and 237.775s total, finished with 20 total PASS and one unrelated pre-fix cargo FAIL (overall exit 1; custody=true). The police tests continued independently. Both real local heroes walked to each real station. Four real interact inputs each charged only the initiating player's one gold, froze only that seat, displayed the themed arrest caption, held for 121 physics frames (~2.017s, target 2s), then released safely grounded near the actual approach position. The other seat stayed unaffected. Both personal purses started with 3 and ended with 1. Both Ridge orders waited for the actual patrol wagon's parked transaction dwell. The actual pose during custody was `idle` in three cases, `sit` for Ridge P2; this is a functional snap to the cart seat, **not** polished arrest entry/exit choreography.

Collision-only arc probe: at Bog, the tested straight arcs collided; lateral control offset −2.6m / lift 1.7m was clear both ways for both actual hero colliders. Ridge had multiple clear offsets; no live motion or asset changed by this diagnostic. Cart visual geometry has no equivalent solid collision proof; a future staged animation requires rendered clip/collision checking. No assertion that the arrest looks professional or that a rendered controller/device has been tested.

Raw log: [`cloud-custody-pre-fix-main.log`](qa/cloud-dock-custody-2026-12-25/cloud-custody-pre-fix-main.log), SHA-256 `184fe60bc693cffaa304a090cf7eb900a081af156f14761737d498730f950664` (21,134 bytes), exact native stdout/stderr retained. It intentionally documents the original cargo regression and shutdown warnings, not a successful full-world Cloud ride before the fix.

## Reproduction

Using the complete imported game checkout, an isolated data directory, and normal Godot 4.8 runtime:

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 \
  --script res://tests/cloud_pedestrian_boarding_and_custody_main_qa.gd -- \
  --skip-shader-warmup --skip-custody
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 \
  --script res://tests/cloud_pedestrian_boarding_and_custody_main_qa.gd -- \
  --skip-shader-warmup --custody-only --probe-custody-arc
```

Do not run concurrent full Main assemblies on memory-constrained QA hardware. One natural Cloud→West route was physically exercised; other ring legs have schedule/geometry-only verification, not four rendered rides. LAN/device/graphical controls and all new-release packaging remain separate acceptance gates.
