# Shared Godot shader shortlist

Reviewed 2026-12-19 against the Grand Adventures art checklist. These examples are **screened references, not installed dependencies or verified gameplay shaders**. Start with one representative scene and keep the current material as the comparison. Prefer a clearly better view at normal play distance over a clever technique that only wins in a close-up.

| Order | Source and reported code license | First useful experiment | Limits and pass criteria |
| --- | --- | --- | --- |
| 1 | [Snow Cover Shader, gennai](https://godotshaders.com/shader/snow-cover-shader-snow-that-builds-up-and-thickens-the-mesh/) · MIT | Compare an irregular, slope-aware cap on a Wind-Bell roof edge or rail cap. Keep the existing Godot snow footprint and compaction system. | The sample pushes render vertices and expects dense meshes. Start with a material-only adaptation or limit depth to non-walkable trim. Do not displace paths, stairs, hit surfaces, or the regional footprint atlas. No glitter at distance. |
| 2 | [Wet Floor Shader with Puddles, gennai](https://godotshaders.com/shader/wet-floor-shader-with-puddles/) · MIT · [downloaded reference](shader-reference-downloads/wet-floor.gdshader.txt) | Trial real meltwater in a masked low spot at the Honey Patrol ramp. Compare away from the route at a matched angle. Second candidate: thin amber residue and small drip pools on the Bee Cave floor, using warm lamp sheen instead of blue sky. | Keep dry powder, packed snow, standing water and honey distinct: dry powder gets soft crystal glints in the base snow material; packed snow can have a smoother sheen; use this puddle effect only for liquid. Keep flowing honey and waterfalls on their own materials. This is a transparent extra pass: compare against an opaque material variant in Compatibility and Forward+, including split-screen. No collision, traction, global weather or reflection requirement. |
| 3 | [Vertex-paint-controlled 3D wind sway, buddhanomad](https://godotshaders.com/shader/vertex-paint-controlled-simple-wind-sway-shader/) · MIT | Keep Honey Bog reed roots and banner ties still while their tips or loose hems move. Feed Grand Adventures' existing regional wind rather than adding a second world wind controller. | Borrow the anchoring idea, not the source's unshaded/transparency defaults. Preserve existing materials, foliage shadow/LOD behavior, batching, and contact with terrain. Check the same fixed-camera gust with two local views. |
| 4 | [Rising Column on One Quad, gennai](https://godotshaders.com/shader/smoke-shader-rising-column-on-one-quad/) · MIT | Upgrade one chimney or campfire plume first. Compare light wisps at a natural distance, then consider selected other stationary sources. | The card approximates lighting and does not replace world fog. Keep Casey's trailing sprint puffs, Mount Gloom's ash, and the externally visible Bog cloud as distinct effects. Limit transparent screen coverage in split-screen. |
| 5 | [Triplanar Stochastic Terrain, DevUndead](https://godotshaders.com/shader/triplanar-stochastic-terrain-shader/) · MIT | Reference for breaking obvious texture repetition on one near cliff face. Try an albedo-only texture variation in the existing biome material first. | The original mixes several channels and takes multiple samples. Do not install it over the whole world, swap the current biome mask, or run the full version on Android without measuring it. Geometry still has to provide the mountain's silhouette. |

## First project adaptations on main

- **Wind-Bell:** Snow deposits unevenly along one front gate eave and leaves a little exposed green tile. Uses the existing render batch and texture; no extra draw or collision. [QA](../tests/windbell_gate_drift_qa.gd).
- **Honey Bog:** One measured apron of the southern honey pool gets a damp sheen, with no new overlay, geometry, or change to the honey. Player 2 can still walk the nearby route. [QA](../tests/bog_wet_apron_qa.gd).
- **Summit Camp:** One small moon-gray plume replaces the old ash emitter on that campfire only, sways with local gusts, and fades at range. Player 2 still lights and saves the original checkpoint; other campfires retain their usual smoke. [QA](../tests/summit_fire_wisp_qa.gd).

Native Godot logic and scoped Compatibility visual checks passed. No physical-device, map-wide or Forward+ performance claim. The untouched upstream text files are still reference copies, and other candidates are not installed.

## Downloaded copies

The five reviewed upstream code snippets and their notices are stored as [inactive reference files](shader-reference-downloads/README.md). The files end in `.gdshader.txt` intentionally so no game scene or Godot import is changed.

## What not to import

- The [Waterfall shader](https://godotshaders.com/shader/waterfall-shader/) is a 2D canvas example. The shape of the foam at the bottom is useful visual reference, but keep current 3D waterfall meshes, real source/outlet, and catchpool contact.
- The [2D Shader Lighting add-on](https://github.com/masonkieth/godot4-shader-lights) doesn't solve 3D cavern lighting. The [fake light projection](https://godotshaders.com/shader/fake-light-projection/) is Forward+ only; it isn't an Android lighting baseline.
- A shader post's code license does **not** license the example images, textures, models, or commercial pack. Use owned assets. If an author’s code is later imported, verify the applicable license at that time and retain the complete required notice with the imported code. No source code or assets from the above pages were copied into this pass.

## Acceptance before main

1. Preserve routes/collision, split-screen independence, current renderer fallbacks and concept-driven art. Start on one existing asset or small patch with a switch or reversible local material override.
2. Use the same camera, lighting and weather for before/after. Verify Compatibility and Forward+ before rollout; an author's renderer note isn't a project test. Profile near and far, especially on Android and split-screen if the effect adds geometry, transparent passes, or extra texture samples.
3. Record chosen site, upstream source and license, matched screenshots, and measured costs in [WORK_CHECKLIST.md](WORK_CHECKLIST.md). Until this is done, keep each candidate marked reference-only.

### Spatial vapor replaces standard smoke cards

Use [the shared spatial vapor effect](SPATIAL_VAPOR.md) for chimney, incense,
campfire, kiln, mouth and honey-pot smoke. It is not camera-facing; the old
Summit card remains only as a licensed reference. Keep embers and ash flakes
separate, and use the small plume budget rather than scaling it up to cloud size.
