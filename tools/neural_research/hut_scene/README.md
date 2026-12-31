# StumpHome offline neural deferred scene experiment (RTX4090)

Experimental authoring only; not an in-game renderer or release. The genuine
learned model uses reduced source geometry's cheap combined RGB, geometric
depth/normals, exact object/material-family cues and camera/light directions.
No high-quality target RGB, fixed per-camera identity, world/pixel location or
teacher image is an inference input. This is **not** the distinct one-photo
cardboard/implicit-field experiment; the cue geometry is still real reduced
scene geometry and would require a measured runtime implementation.

## Exact source and boundaries

Reused the owner-authorized existing packed `Hut-Winter-Cycles-Teacher.blend`,
SHA256 `c5096af7abd8950c6a799e65d1b160a20f2f91346e01eaa3ad4894d9dd511d26`,
which previously exported the actual native Main StumpHome yard, house, snow,
tree placement and actual honey jar from original game geometry (97 distinct
mesh records and 303 instances). The original teacher documentation records
hero source GLBs in authentic fitted rest poses, not exact animated frames;
shader families were approximated by offline PBR materials and photographic
lighting. It is a synthetic physically traced teacher, **not a photograph,
the user's art direction image, or an actual current native screenshot**.
Current StumpHome/StumpHouse/StumpWood, exact Stiffles/Larry and honey jar
source blobs match the documented teacher provenance. Current general
BuildingMaker/Dress/Lawn and native shaders have changed since that teacher;
no claim of perfect current in-game pixel equivalence. Original scene, rigs,
geometry, collision and default renderer were not modified.

Teacher photo material references are the prior CC0 Poly Haven snow_01,
snow_02 (Rob Tuytel), pine_bark and snowy_hillside HDR environment:
https://polyhaven.com/a/snow_01, https://polyhaven.com/a/snow_02,
https://polyhaven.com/a/pine_bark, https://polyhaven.com/a/snowy_hillside.
No new external material or model was downloaded. The packed authoring scene
remains a separate owner-private artifact; the source hashes, per-camera
capture manifest and exact 32 data-file hashes identify the inputs.

## Reproduce the GPU study

With the already verified native packed teacher and existing Blender 5.1.2
OptiX + Python Torch 2.8.0+cu129 CUDA environment, run a new disposable output
folder (do not mix different sample counts or camera sets):

```powershell
$env:CYCLES_GPU='1'; $env:DENOISE='1'; $env:NUM_VIEWS='16'
$env:WIDTH='512'; $env:HEIGHT='288'; $env:SAMPLES='32'; $env:PILOT_MAX='16'
$env:DATASET_DIR='path/to/new/pairs'
blender -b Hut-Winter-Cycles-Teacher.blend --python render_pairs_bounded.py
python train_torch.py --dataset path/to/new/pairs --out path/to/new/model --device cuda --steps 1800 --batch 4 --patch 96
python export_tensor_weights.py --local-checkpoint path/to/new/model/best_neural_renderer.pt --out portable_hut_weights.npz
```

The 16 camera rows split 12 train, 1 validation, 3 heldout whole cameras
(13–15). Actual OptiX paired generation completed 29.2s including scene
setup; original expanded mesh triangles 2,519,998 → 1,316,723 for reduced
geometry cues. This is not a game frame rendering performance measurement.
Blender 5.1 renamed native Object/Material Index EXR pass channels; the
reader now accepts those exact names, refusing missing or ambiguous cues.

Training fit the 238,707-parameter residual U-Net on actual RTX4090 CUDA
in 20.785s, 1800 validation-selected steps. Torch peak allocated 149,586,944
bytes and reserved 230,686,720 bytes (not whole-process VRAM).

## Heldout results and actual independent inference

Mean over the 3 entirely unseen **camera views of this same scene**:

| Metric | Cheap native cues | Train-only linear calibration | Learned |
|---|---:|---:|---:|
| PSNR (dB) | 12.133 | 21.982 | 26.774 |
| RGB MAE | .207043 | .059184 | .032812 |
| SSIM | .215257 | .609424 | .789068 |
| Gradient MAE | .223754 | .085925 | .041989 |

Compatible-depth/semantic reprojection on two heldout adjacent camera pairs:
~64.7% compatible pixels, temporal delta error mean .098473 cheap,
.034838 linear, .025836 learned. This is not animated character/foliage
video stability. The whole-frame comparison demonstrates learned trees,
snow, hut and lighting, but sign lettering, fur/facial detail and foliage
microstructure remain visibly blurred, and some snow shadow details differ
from the teacher. It is not approved for ordinary gameplay.

Portable tensor pack `portable_hut_weights.npz` (895,579 bytes, SHA256
`b432b9fbba15029cb622b4a2b867a73dbe89683d360ca3107ccd511cb1cc5b0c`)
contains exact float32 weights and normalization, no executable objects.
Independent CUDA process used a fresh directory containing only manifest
and the three cheap heldout EXRs, **no teacher images**:

```
python infer_portable.py --weights portable_hut_weights.npz --dataset cue-only --out predictions --device cuda
```

The independent loader uses allow_pickle=False, checks exact architecture
keys/shapes and finite tensors, and reproduces all three PNG predictions
pixel-for-pixel (max difference zero). Initial training-process heldout
inference measured ~9.3–10.4ms per 512×288 frame; independent process first
call 203ms, warm 7.07/7.26ms. Both exclude feature extraction and geometry
rendering and include tensor transfer/output. **No realtime FPS, performance
gain, Android inference or live game renderer claim.** A true game-backed
G-buffer and measured native GPU inference/temporal integration remain next.
The demo never replaces the game's authoritative source geometry or assets.