# Decouple optional static scatter from speculative terrain support

Current main 4fa18e5 / runtime 542684. Physical Windows prior trace 19/21
terrain publications optional, 12 scatter-dependency registrations 118.5ms
plus 7 direct proximity 77ms. Prior native phase attribution showed Jolt
live body registration dominates; pacing alone did not improve wall time.

The original 48m actual body/velocity lead selected complete original
scatter batches by their 3D AABB. Every selected row then requested the
entire overlapping terrain-cell set from its batch's XZ envelope.
Those dependencies can be unrelated to actual actor approach or elevation
and can extend >90m away. The original absolute baked static instance
transforms do not depend on creation of the ground body. Original
DRESS.put_batch already publishes exact near/plain/speck meshes, instance
buffers, original materials/LOD/shadows and Things metadata/native shapes.
Do not substitute lower-quality plain proxies while an original row is in
the normal physical lead. Keep the exact original row and all interactions.

Optional scenery no longer requests unrelated terrain bodies. Direct
terrain points, actual source skyline proxies, all exact swept body
support, mandatory startup pins, transport/checkpoint reservations and
local snow support retain the original terrain requirements. Original
scatter row can publish its static visual/interaction/collision object
under the same bounded optional token even if some floor dependencies
remain cold. Its original native Things shape-count certificate is still
required. New SHAPE_READY explicitly means native scatter shape
registered but original terrain dependencies incomplete, not a READY
admission. Exact requests on MISSING still wait for all original
dependencies before publication. Exact requests on ATTACHED/SHAPE_READY
request all original dependency keys, and a one-shot caller is sufficient:
only explicit requests enter the small support-waiting list; promote
after every actual terrain cell is READY. No global speculative wait
loop, no duplicate model or collider, no extra physics thread calls.
Real arrival/transport decor checks call that same exact request path,
not a visual rank. Snow's original exact union calls unchanged.
The exact swept actor broadphase additionally includes actual native
numeric-solid cylinder bounds (4m fixed native cylinder height and
snapped radius) because some tree/stump drawing meshes are shorter.
The original visible geometry AABB and terrain dependency envelope are
unchanged; swept query includes .1m original safety expansion across
bin seams. Genuine airborne body may not move into a SHAPE_READY
batch until all original floor and native scatter certificates complete.

This leaves original optional scatter selection and number of Things
rows intact (a static row can be mounted earlier than before, still under
the same count budget). It specifically avoids terrain Jolt registration
that was only a speculative scatter dependency. It does not claim
rendered FPS or fewer native scatter shapes, and does not change shaders,
models, texture fidelity, render ranges, collision transforms, or
physical terrain triangles.

## Actual original source proof
Native scoped exact low/high source pair, original lower5/129 and High
125/343 mandatory startup, original prepared high SHA256
a9652481c43457fbb818e8f6693b03d9b419aba8726b1136840d86121c8f0c72.
Representative authored coordinates and actor velocity predictions
(1/2/4s) with actual camera. Detached startup manifest comparison computes
all original scatter dependencies versus exact direct terrain interest.

| route | direct missing cells (retained) | dependency-only cells (avoided) | original terrain tris deferred | farthest dependency |
| --- | ---: | ---: | ---: | ---: |
| Hut lower/high | 0 | 0 | 0 | - |
| West lower | 5 | 4 | 8,200 | 91.0m |
| Jade lower | 6 | 3 | 13,540 | 85.0m |
| Upper checkpoint high | 0 | 2 | 12,738 | 81.2m |

Other providers on those respective routes no additional keys. This
counts per-route initial pending work, not independent cumulative
terrain cells or PC wall seconds. The actual native test exposes the
same original mandatory support, body and camera requests.
Actual non-solid West bush/loose snow rows preserve the exact
Things list and real around/_loose interaction indices without
registering a collider or queuing distant floor. Actual cold West
leaning-pine row publishes native cylinders; exact original transforms,
snow, mesh refs and complete MultiMesh bytes match the ordinary
DRESS reference, including every original near/plain/speck range,
material and cast shadow. Terrain deps stay MISSING and unrequested.
Actual airborne swept body is denied; exact request submits original
complete terrain dependencies; snow/destination checks cannot treat
SHAPE_READY as READY. A one-shot request autonomously promotes after
actual native floor certification, without caller polling; same row,
original collider and model refs retained, actual body sweep then admits.

Native scoped 33/33; selective scatter26/26, shared budget10/10,
periodic submission37/37; old synthetic Life fixture had pre-existing
mock water-field/cleanup warnings. No full Main/hardware/GPU/Android
test. Hold release; actual Windows retake required to measure whether
less terrain Jolt work improves complete moving route/dwell.

## Exact real ENet snow retake
Frozen scatter source f31336031ac6423342652eb5fca24912979973d5, existing `tests/snow_lazy_window_host_qa.gd` and separate genuine lightweight ENet peer, host25/25 + peer4/4 both exit0. Original 70/188 High and exact Lowland window jitter/terrain/batch unions identical to prior eager reference, Bowl818/35 preserved and high125/343. Actual authenticated remote P2 East waits original full native support with no RNG or retry while independent supported local West selects, fake remote denied. One-shot mandatory windows become full READY; exact surface and formation samples equal old eager, real entry one roll and safe-town retreat, disconnect clean. Total scoped regression check count 178 (33+43+37+10+26+29). Not whole client-world/LAN package certification or GPU FPS proof.
