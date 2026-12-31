# Native high-quality foliage atlas GPU compression — December 31, 2026

Two high-resolution, shared original landscape textures were previously uploaded lossless/uncompressed by Godot: `assets/textures/land/plants.webp` (2048×2560 RGBA, ordinary full-detail foliage, pine and far tree cards) and `old_leaves.webp` (2048×1024 RGBA, the original old-tree crowns). Change only their Godot `.import` settings to existing high-quality VRAM-compressed mode. The exact source images, dimensions, shader sampler/alpha cutoff, old-tree geometry, wind/snow/near and far asset behavior, and texture-quality settings are unchanged. Plants retain all 11 mip levels and existing alpha-test coverage preservation at 0.45. Old-leaves retains no imported mip levels, its original setting. Source masters remain intact. The project's existing `import_etc2_astc=true` platform setting generates both BPTC desktop and ASTC 4×4 mobile payloads, the same platform formats already used by its terrain atlases. This does not introduce a new mobile-format requirement beyond the existing terrain. It is not a physical Android GPU compatibility test.

Original immutable source SHA256:
- `plants.webp`: f0b09de0bd22de31531f0cc16142809120c6bb883c3eb2c5641146ea03d080e0
- `old_leaves.webp`: f1f66deaf00037b04d7bc56e42870ca0646beA6b2df08e2ec262ea0fe46fa8ab (case-insensitive hexadecimal)

Godot 4.8 native import completed exit 0. Both existing original image UIDs preserved. The compressed desktop format was original-dimension BPTC (native Image format22); Android-target imported ASTC 4×4 (format35) payload was independently loaded and CPU-decompressed natively. Both generated format payloads have identical byte size. `plants` 27,962,020→6,990,560 bytes including mips; `old_leaves` 8,388,608→2,097,152 bytes; no downsampling. Imported compressed files are modestly larger on disk than the prior losslessly stored source (`plants` 4.33→6.99MB and `old_leaves` 1.55→2.10MB); that is a deliberate small disk-for-GPU-memory trade, not a download-size improvement. Original WebPs are unchanged. No near material texture resolution downgrade.

Actual GPU texture monitor on RTX 4090 native Godot Compatibility/OpenGL, identical 960×540 viewport profile: 5,224,739 base renderer bytes before atlas loading both runs. Original two resident atlases raised to 44,371,571; new compressed atlases to 15,011,539. Atlas allocation delta 39,146,832→9,786,800 bytes, saves 29,360,032 bytes (28.0MiB / 75%). Actual rendered view allocation also fell by exactly this amount for both landscape foliage and old-tree captures. Engine static allocations and phone shared RAM are distinct metrics. No full-world or Android device measurement claimed.

## Native image/alpha comparison (8-bit channel scale)

| Atlas | Desktop BPTC alpha threshold disagreement | Desktop opaque RGB MAE | Android ASTC alpha threshold disagreement (CPU decoded) | ASTC opaque RGB MAE |
|---|---:|---:|---:|---:|
| Plants | 0.0278% | 1.022/255 | 0.0261% | 0.797/255 |
| Old leaves | 0.0000% | 0.995/255 | 0.0000% | 0.820/255 |

Desktop alpha coverage (same actual shader cutoff 0.45, using >=115 of 255): plants 30.9705→30.9538%, old leaves 49.5635→49.5635%. Android-target native CPU-decoded plant coverage 30.9666%, old leaves 49.5635%. No large leaf-edge or silhouette loss; texture data full image PSNR 45.3/45.1dB desktop, 48.0/48.2dB ASTC. The actual native material and tree rendering used original pine near/far mesh, blossoms, maple bushes, ferns, and original elder/gate old-tree crown meshes. Wind disabled for deterministic comparison only inside the test; game code/assets are unchanged. The actual original lossless imported `.ctex` was retained in the isolated editor import cache for the tight reference render, not re-created/resampled. Near 960×540 orthographic crops cover branch, snow, foliage and crown detail (foreground 41.5% / 56.5% of frame); RGB foreground MAE 0.940/0.681 of 255, foreground PSNR35.54/41.29dB, silhouette disagreement 0.0399%/0.0091% for plants/old. Full-frame PSNR39.36/43.76dB; wide same-scene overview PSNR46.16/60.18dB. No new renderer path or asset degradation beyond hardware block compression. Actual paired images kept as native QA evidence outside exports.

## Reproduction

Use an isolated project with custom user dir `GA-Dot-20261231-QA`, never player saves. Baseline original `.import` files may be restored and reimported in a separate matching source copy; run the same actual native fixture against prior and new settings, then native ASTC payload read. For an editor that retains its exact original `.ctex` after import, optional `--foliage-original-ctex` uses the native original texture directly for tight comparison; no replacement pixels are generated. Set `DOT_FOLIAGE_QA_OUT` to an existing isolated output folder. In each profile use `--foliage-close` for the tighter actual same scene. Do not use `--foliage-original-ctex` unless those exact original native files exist. For ASTC CPU native validation after candidate import:

```
godot --headless --path . --script res://tests/dot_foliage_astc_payload_qa.gd
```

For authentic actual native desktop visual/VRAM comparison:

```
godot --path . --rendering-method gl_compatibility --resolution 960x540 --script res://tests/dot_foliage_compression_native_qa.gd -- --foliage-close
python tools/land/dot_foliage_compare.py <isolated output folder>
```

Python comparer consumes `baseline`, `candidate`, `astc`, `close-baseline`, `close-candidate` outputs. Exported Android ASTC actual device retest still required. The existing source/compiled physical package certificate is not bypassed; any affected asset-source fingerprint must be regenerated through ordinary certification before package admission. No build released and no gameplay/world placement changes.