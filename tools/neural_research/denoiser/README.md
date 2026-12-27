# Neural shading: small learned guided spatial denoiser

Offline experiment only. The authentic factorized photo neural model is frozen, and its exact original geometric/lighting pipeline is reconstructed with its full weights. The native geometry ID, depth, geometric normal, shadow-visibility proxy and the network's own predicted RGB and albedo are the only denoiser inputs. Ray-traced RGB is supervision or evaluation only; reference albedo is never loaded by this experiment.

At two radii (1 and 2 pixels, eight neighbors each), a material-ID/depth/normal compatibility mask forbids cross-surface sampling; predicted reflectance, visibility and radiance differences reduce support across texture/shadow boundaries. Two filter candidates per scale smooth RGB or log illumination factor while preserving predicted albedo. A trained, material-specific bounded residual combines 4 candidates with 8 local confidence/variance/color cues, per RGB channel. 384 fitted coefficients, correction bounded ±0.075 in normalized display RGB. A predeclared convex-only blend baseline (16 coefficients) is also evaluated. There is no frame-to-frame history, new scene content or teacher texture lookup.

## Reproducibility and data
Run:
```sh
OPENBLAS_NUM_THREADS=4 OMP_NUM_THREADS=4 python experiment.py --source ../neural-shading --out .
```
The original data_photo_v2 heldout indices are i % 5 == 4, same as original model; 64 original train views only enter fitting, 16 separately shifted camera/light views only enter evaluation. The two 768×480 preview captures only enter evaluation. No selection/tuning on heldout. Original model weight SHA and all frame lists are in metrics.json. Values are normalized sRGB, evaluated over all valid geometry pixels, excluding original sky. Fine-detail mask is predicted-albedo gradient >.025 on native continuous geometry; boundary mask is native ID/depth/normal discontinuity. Gradient error measures target vs predicted adjacent RGB differences within same material. Reference sky is composited identically into all display panels only.

| Metric | Original | Convex spatial | Learned spatial residual |
|---|---:|---:|---:|
| All PSNR | 24.208 dB | 24.646 dB | 24.823 dB |
| All MAE | .04174 | .03915 | .03820 |
| Shadow PSNR | 23.015 dB | 23.349 dB | 23.536 dB |
| Native boundary PSNR | 20.424 dB | 20.769 dB | 21.041 dB |
| Fine detail mask PSNR | 24.596 dB | 25.140 dB | 25.356 dB |
| Gradient error MSE | .002513 | .001913 | .001728 |

All 16 heldout frames improved, overall 13.21% lower MSE over 4,089,984 RGB values; all four material categories improved 6.01–16.29%. High-res frame004 PSNR 25.784→26.300 dB (−11.20% MSE); frame019 25.747→26.341 (−12.77%). These are higher-resolution re-renders of heldout camera/light views, not two additional independent scene geometries.

Visual inspection: clearer silhouettes and smoother erroneous grain and seams, but snow micrograin is somewhat softer and the underlying learned material still cannot reproduce all reference rock texture detail. Numerical closeness isn't proof all fine artist-authored details survive; use moderate strength and validate actual game assets. No temporal stability or runtime performance claims; no matching temporal sequence supplied and no production integration. Shader implementation would need correct runtime native buffers and actual device evaluation.
