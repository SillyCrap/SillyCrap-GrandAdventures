# Neural volume lab — Smoke / Honey Steam

Graphics → Neural Rendering • Experimental → Smoke / Honey Steam adds a fourth isolated experiment beside Scenery, Photo scenery, and Larry. It does not switch any renderer or global graphics setting during gameplay. The ordinary game's `SmokePlume` is untouched, and the lab has no game-world, save, weather or character references.

The original/raw mode here is the **8-step numerical experimental baseline**, not the game's conventional SmokePlume renderer. Cycle the actual controller-focusable mode button through Original/raw, Learned, Dense reference, and Compare. Other focusable buttons freeze/resume time, switch honey/cold smoke, change wind, rotate the sampling view, change light direction, and close. Existing Back closes the entire lab. The preview layout uses fixed optical data-texture dimensions and a responsive aspect-ratio display; the existing pause-menu layout scales it for split seats.

## Authenticated runtime inputs and lifetime

The actual trained sparse8 model (23 optical/geometry/condition inputs, ReLU 48/32, two residual outputs) is identical to the previous held-out volume study, with first-layer normalization folded into a float-weight Image. `assets/neural_volume/weights.res` decoded SHA-256 `21747617cde8c95f0b668993d6bb187b1a69816e79c902cf8943635d986bc69b`. Eight original noise Image chunks reconstruct the exact float 64³ texture, decoded SHA-256 `5420321b5d1b3e6b611fcdaaa26451fdaa13886407dada07683e825aa175860d`. Strict format/dimensions/hash checks refuse mismatches and retain raw fallback when possible. Native .res resources are included by existing all_resources export presets; no new raw-file export pattern is required.

The live shader chain evaluates a coherent 3D density field, prefix-scans directional extinction, integrates Beer–Lambert opacity/scattering/centroid, creates exact coarse/sparse inputs and Gaussian/gradient features, applies the exact trained MLP on-device, and displays optics through a common color transform. Packed 12-bit scalar pairs in RGB8 numerical viewports avoid requiring HDR render targets. The dense 64-depth-step reference is the same numerical model, not a path-traced fluid simulation. Its deliberately expensive chain is absent unless selected. Raw starts with 9 passes and absolutely no weight texture, learned adds the coarse and reconstruction chains (19), dense alone releases raw/coarse/MLP (9), and Compare enables three paths (28). Switching out removes and frees obsolete viewports; page hiding stops updates before deferred free. Leaving the volume experiment releases its entire isolated scene. No video frame or movie is used as an input.

## Verified results

Exact main source base d0020b772956e7acc544febb7db2cfd6a71b4684, PauseMenu prior blob 139e347d231d4bbbb4ce10aebcd39bc77de208c6. No other prior production source file was changed. Godot 4.8 full actual production PauseMenu smoke controller test 76/76, including all prior 43 scenery/Larry/photo checks, exact model and noise resources, real controller navigation and shader bindings, every lazy mode/release, freeze/resume, narrow 640×360 split fit (scale .528634 while numerical data target stays 120×360), switching/closing/back, and unchanged settings/save dictionary. It uses real native resource imports but a fixture without the ordinary game-world startup.

The integrated shader cores are byte-identical to the previously executed actual GLES3 shader cores except include-directory spelling. All six shader programs and 23 independently checked feature channels were executed against withheld warm/cold frames using llvmpipe; numerical MLP parity against original NumPy using the same inputs MAE ~3.5×10⁻⁵/3.3×10⁻⁵, maximum ~0.000123. End-to-end output versus original NumPy MAE ≤0.000358. On two complete 24-frame native shader trajectories, optical MSE versus dense reference decreases 83.79% warm and 87.73% cold relative to the unlearned sparse guide; frame-delta error decreases 71.89%/74.75%. Actual 48-frame moving example generated in isolated lab, not gameplay footage. Metrics are in `tools/neural_volume/shader_parity_metrics.json` and `shader_motion_metrics.json`.

Important limitation: actual displayed Godot pixels were not verifiable in this environment (headless dummy, no working display socket). EGL genuinely executes exact shader source and headless Godot validates parsing/native resource bindings/controls; we have not proven the actual Godot Forward+ viewport order and color handling or on-device FPS, graphics compatibility, temporal flicker elimination, or real-world smoke replacement. Fine details can still be softened. Keep this experimental and opt-in; in-world fire/smoke/snow integration is separate future work.

## Authoring and numerical reproduction

`tools/neural_volume/authoring/study.py` is the actual training/reference study, with original `weights.npz` retained. `export_runtime.py` reconstructs the exact binary buffers; the Godot packer converts them to export-safe Images:

```sh
python tools/neural_volume/authoring/export_runtime.py /tmp/volume-raw
godot --headless --path . -s res://tools/neural_volume/pack_runtime.gd -- /tmp/volume-raw /path/to/assets/neural_volume
VOLUME_RAW_DIR=/tmp/volume-raw python tools/neural_volume/verify_gles.py --movie
godot --headless --path . -s res://tests/neural_volume_menu_qa.gd
```

The EGL verifier uses exact shader sources and creates its own evidence output. It requires NumPy, SciPy, Pillow, ffmpeg for moving footage, and GLES3/EGL. The game lab itself requires none of these external Python tools.
