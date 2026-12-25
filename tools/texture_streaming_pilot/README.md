# Native Godot 4.8 texture streaming pilot — isolated, not enabled in shipping game

Godot 4.8.stable.official.6b1d9928d, experimental native `StreamedTexture2D`.
References: [Godot texture streaming](https://docs.godotengine.org/en/4.8/tutorials/rendering/texture_streaming.html), [StreamedTexture2D](https://docs.godotengine.org/en/4.8/classes/class_streamedtexture2d.html).
No shipping project setting, material, master texture, existing import sidecar or texture reference is changed. This folder is ignored by the main Godot project.

## Reproduce from a clean repository

From repository root, copy this folder (including project.godot, plugin, scripts) into a fresh, separate directory outside the shipping project. Make standard/ and streamed/ in the separate directory. Copy the two original repository files into both folders:
- assets/shared/world_detail/wool_016_color.webp (git blob a6b9c85cae0f42f5b59ae7126c32bc68797f1f4d; SHA256 5b9bf953c2f496f354fd74eda87116818c520fe2b67544d7b98dd679c91c48d3).
- assets/textures/cloud_dock_stone/footing_albedo.webp (git blob 81012965452c15f367de567b90af61c476ac2b67; SHA256 80e682b2a623767558043bc0b9fdd96e6169bed569da58ecb3027a5bb8b4113f).
Do not resize/renormalize/replace source master. Run stock Godot:
```
godot --headless --editor --path /isolated-pilot
godot --headless --path /isolated-pilot --script verify.gd
```
The editor plugin selects the stock importers, sets high quality and mipmaps (where offered), and presses actual native Reimport; native confirmation only applies to disposable duplicates. Editor creates its own .import/.godot products. Never hand-edit or check in generated fixture data.

## Native tests (14/14)
Both original files 512x512 opaque RGB. Native importer actually generated BPTC and ASTC .stex variants; ordinary native imports use equivalent high-quality VRAM compression and mipmaps. Both resources loaded as expected classes, report full 512x512 and 9 mip levels. Decoded full-resolution BPTC RGBA8 pixels exactly equal ordinary native imports for each image. Source-to-stream compression PSNR is 48.71 dB (stone) and 47.40 dB (wool); this loss is the same as the ordinary high-quality compressed baseline, not a new downgrade. Both copies match the original Git source SHA256 exactly; native chain length and source decode are asserted. get_width/get_height/get_image always report or read full-resolution on-disk data and are NOT evidence of resident mips. ASTC generation verified, ASTC decoded parity still device-pending. Headless Forward+ reports memory monitor 0 because graphical residency is unavailable; no FPS/VRAM claim.

## Device-only follow-up
On an isolated GPU-capable PC or supported Android, keep ordinary texture references for UI, alpha-cutout foliage, transparent/critical atlas, Tarot/menu, cube/array/3D, DDS/KTX and custom/triplanar materials until independently validated. Streaming experimental, only Forward+ or Mobile. No Compatibility/2D activation. First test on isolated standard UV materials. Compare identical camera, resolution, texture sampling and scenes using the actual device driver. Run ordinary baseline with default streaming disabled. Then in the separate project only enable rendering/textures/streaming/enabled before launch (restart) and set min_lod=0 (full quality available), max_lod 2–3 as tested (relative to 4096), choose practical budget after profiling. Run:
```
godot --path /isolated-pilot --script device_probe.gd -- --texture-streaming-pilot
godot --path /isolated-pilot --script device_probe.gd -- --texture-streaming-pilot --streamed
```
The probe requires actual graphical Forward+/Mobile renderer, explicit flag, and enabled streaming for streamed run. It renders two identical UV quads, logs frame times and aggregate actual memory telemetry in far/near/return windows, and requests native flush only after near-view frames. A separate device baseline with 2K/4K actual eligible world textures and representative camera routes, split-view worst case, heap/VRAM, mip latency and screenshot comparisons is mandatory before production admission. 512x512 only demonstrates the importer and preservation. Aggregate streaming memory is not per-texture residency or total VRAM. A flush completes pending requests, not unseen materials; avoid duplicate startup loads. Keep full-mip near quality and verify no distracting pop-in.

## Shader admission
The two source assets are suitable as **fixture** opaque images, not automatic production candidates. Existing wool weave uses scaled UV; cloud stone may sample triplanar/world coordinates. For custom UV/projection, ensure actual sampled-coordinate derivatives drive STREAMING_LOD. Godot doc reference normalized to 4096:
```
vec2 dx = dFdx(sample_uv);
vec2 dy = dFdy(sample_uv);
float px_sq = dot(dx,dx);
float py_sq = dot(dy,dy);
STREAMING_LOD = 0.5 * log2(max(min(px_sq,py_sq), max(px_sq,py_sq)/256.0)) + 12.0;
```
Clamp numerical zero appropriately. For multiple contributing projections use conservative minimum LOD across meaningful samples and test grazing views; don't apply this to all existing shaders blindly. Texture feedback is per material; ensure maps in each material agree in intended LOD. Preserve all master textures; production changes must be opt-in, renderer capability-gated and individually reversible after visual/lifetime/device QA. Do not turn on global shipping streaming or touch existing imports yet.
