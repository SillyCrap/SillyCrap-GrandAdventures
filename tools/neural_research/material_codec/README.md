# Photographic neural material codec (offline proof)

One shared decoder trained on actual Poly Haven CC0 snow, stone, wood 4K
RGB, tangent-space XYZ normal and roughness maps. Source reference manifest:
../neural-shading/photographic_teacher/MANIFEST.json. Source images are
not required to decode a previously encoded latent, but must be available
to encode a new material. This is a neural material codec, not radiance
inference, upscaling a game framebuffer, or a replacement for physics.

Each 8x8 patch has 448 8-bit source values. Shared PCA initialization and
a supervised residual neural network decode 16, 32 or 64 signed quantized
latent values per patch. 84,000 train / 24,000 spatially held-out patches;
held-out reference tiles are encoded as expected for any codec, with no
decoder supervision on those macrotiles. Original source resolution 4096.
Reported patch and lapped comparisons are reproducible with study.py and
overlap_test.py. Decoder weights are included, source maps are not.

A 64-value patch preserves substantially better material normals than
a conventional 1K resize: mean 31.41 vs 25.36 dB snow, 38.36 vs 28.02
stone, 48.95 vs 43.80 wood across 24 held-out 128x128 regions per material.
The 32-value version has stronger normal detail than 1K but mixed RGB
results; visible block artifacts remain at high magnification. Four
weighted offset phases, each 16 latents, reduce seams, but also soften
detail and underperform 64 independent latents. No claim about GPU time,
total compressed file size, real-time rendering, or production quality.
Comparison image uses actual held-out 128x128 crops magnified under the
same analytical lighting, not a 4K gameplay screenshot.

Next: train a UV local decoder with seamless overlapping context or
multiresolution latents, compare close-up reconstruction against the
exact source physical material, then supervise the factorized neural
lighting model using these learned physical material features. Preserve
original game assets and native rendering until that combined test passes.
