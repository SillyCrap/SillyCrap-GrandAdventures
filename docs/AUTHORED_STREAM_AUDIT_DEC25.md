# Actual authored streaming audit — Godot 4.8, Dec 25

Scope: exact recovered main `2ce40882b5ba6f0c3d908521e70dd3c6dbc523b6` source ZIP, complete original imported assets, native Godot 4.8.0 stable headless. One ordinary assembled Main, then a separate **lower-bake-only** selected publication experiment. No release, no production streaming activation, no approved sidecar, no visual/device FPS claim.

## One actual complete Main, cold terrain cache

The test `tests/authored_world_stream_survey_qa.gd` combines the existing native West Pass walk with the read-only baked survey; no second full world is assembled. Both heroes walk the entire actual 74-point Lantern Town to Jade gate route in both directions without jump, checkpoint respawn or incidental transfer. The real West Pass atlas pin was discovered by the physical walk. The actual P1 narrator daughter original motion/body/model loaded; after the walk she was in Lantern Town (phase 4, model/body visible, no rig failure). At title she is correctly hidden until eligible P1. Snow director has its two original upper-road zones; lowland experiment remains disabled. The actual passenger network has two four-stop ferries, with saddles (297,37.31,-108.4), (-204,84,-500), (-157,225,-911.45), (65,205,-972), and corresponding authored landings (297,37.31,-102.4), (-198,84,-500), (-157,225,-905.45), (65,205,-966).

Actual headless startup timings (concurrent unrelated test on same host; not a device cold-start estimate):

| Native phase | Measured wall time |
|---|---:|
| Base paths/town extension | 1.850 s |
| Terrain heightfield/render cells, exact cache cold/write | 6.869 s |
| Lower world/farm/ridge/valley constructors | 55.646 s |
| High mountain/towns | 9.570 s |
| Mansion/docks/club/mine | 0.896 s |
| Gloom/honey route/harbor/ferries | 5.467 s |
| Final details/paths/camera collision | 5.752 s |
| Mountain total | 86.049 s |
| World budget tidy | 1.132 s |
| Main ready after actual scene attach/registration | 111.631 s |

Peak process resident high-water mark 3,337,768 KiB (~3.18 GiB). No runtime/build/survey script or engine errors before successful route completion. DummyRenderer RID/instance shutdown warnings appeared after teardown; report separately from route passes.

The expensive phase is now primarily **regional procedural constructors and registration**, not simply terrain decode or rendering. Streaming the original terrain bake alone is not equivalent to streaming cities or all world assets.

## Actual physical provider survey

56 registered checkpoints, 336 centers/seat-pad points, five actual StumpHome bunk points, ten transport endpoints, 1193 authored route/routine points and one title camera interest. All 129 lower and 343 high actual original collision shapes returned native face probes with their exact shape indices; zero missing. Survey took 43.606 ms lower and 148.680 ms high. Lower exact SHA-256:
`082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151`.
High exact source SHA-256:
`f4a529990cebd6ed3b344cffdfb0288acff387acc299ba16dd2caa18d1f14711`.

| Actual first-hit provider subset | Home | Checkpoint center/pads | Transport | Route |
|---|---:|---:|---:|---:|
| Lower bake | 0 | 15 | 0 | 33 |
| High bake | 0 | 91 | 0 | 842 |
| Independent floors/bridges/caves/other or unresolved | 5 | 230 | 10 | 318 |

Five bunks are supported by an independent Body, not either terrain bake. Actual transport includes moving saddle/deck/landing and two no-hit points. Twenty-six catalogue route first-hit points unresolved; the catalogue includes elevated/air/actor paths, not a route-failure assertion. Complete cinematic, transport sweeps, all branches and alternate-dimension return owners remain pending. High bake is mutated by compulsory runtime Bee-lantis terrain cut, so original source identity **cannot authorize high partial build** until prepared-generation rebake/certification. Preserve entire sloping surface cells; independent caves/roof/street floors need true XYZ provider volumes.

Drafts saved under isolated `user://` only, both authority gates false. Exact native binary audit SHA-256: lower draft `f60c700f01b6bdd9c649b6308430647720c9cc8706249f9458c83fe93b33b336`; high draft `9318f9ac334758717af28984378a8aeb36e14fc4dc21ada3b54622d994fbd330`. These are local audit outputs only; never packaged as approved sidecars.

## Actual selected lower-bake slice

Using the ordinary Main's native draft, original 6.8 MB lower resource, matching source hash and cell keys, a test-only in-memory authority was granted exclusively in the isolated native test (`tests/authored_lower_stream_qa.gd`). 13/13 checks:
- 8 of 129 actual physical terrain cells prepared initially, retaining 121 original plain skyline meshes;
- detached selected bake/scatter preparation 2.282 s; cleanup retest 1.586 s with the same 13/13 results;
- exact native initial collision and original scatter readiness;
- one distant original cell confirmed physically unbuilt; exact explicit reservation published and certified it;
- all **48/48 actual full-world lower-owned route and checkpoint probes** repeated at identical physical floor positions, 0.0000 m worst difference;
- source and geometry unchanged, no approved sidecar. The isolated tester exited 0; eight ObjectDB/two resource shutdown warnings persisted after explicit cleanup. They occurred only after all native checks completed; separate lifecycle cleanup investigation remains.

This is actual original map bake publication and native physics parity, **not** whole-world streaming, GPU/frame-time performance, or a new production player route. The ordinary full Main walk remained ordinary full collision. Current proof does not grant any production activation: active host movement/respawn/join/transport admission, separate lower/upper/independent floor ownership, static checkpoint registration and high prepared generation must be integrated/tested.

## Reproduce (isolated user data only)

Run from imported game root; avoid a second concurrent full game if RAM is limited.

```sh
export XDG_DATA_HOME=/tmp/gad-authored-stream-audit/data
export XDG_CONFIG_HOME=/tmp/gad-authored-stream-audit/config
export XDG_CACHE_HOME=/tmp/gad-authored-stream-audit/cache
godot --headless --fixed-fps 60 --path . --script res://tests/authored_world_stream_survey_qa.gd -- --startup-profile
godot --headless --fixed-fps 60 --path . --script res://tests/authored_lower_stream_qa.gd -- --experimental-baked-cell-stream
```

Second runner reads the actual lower draft generated by first. Do not substitute an atlas coordinate, synthetic fixture, or approved sidecar. No user save data should be used. The actual full map test may run for several minutes; 3.18 GiB peak native memory on audit environment. The test-scope exact 8/129 count, timings and route data correspond to recovered main above; new authored bakes require new survey and native checks.
