# Neural rendering research — owner direction / Dec 27

**Experimental only.** The owner accepts rough experimental graphics options for
fun and iterative development, not as a replacement for ordinary gameplay. Prefer
realistic fidelity and correct character quirks; no global setting or performance
claim until actual hardware, continuity, and gameplay validation. No new release.

The owner clarified the cardboard idea: **one literal picture of an object
in its place; collision information tells the network where and which direction,
the picture tells it what**. Do not silently use hidden original render geometry,
multi-view source depth atlases, or a held-out reference image as inference inputs.
It is legitimate to learn a 3D prior from source assets **offline**, then carry
only the compact learned field, a single reference photograph and the existing
orientation/pose or collision cue during rendering. Keep original assets,
physics, rigs, interactions, save and networking intact. The learned field is
appearance/shape inference only, not physical collision or game authority.

## Actual offline experiments (separate from production)

- Denoiser: frozen existing Photo Scenery factorized model, learned geometry/
  material/visibility-guided bounded spatial residual. 64 train/16 held-out.
  All 16 improve, 13.21% RGB MSE lower, native boundary error 13.23% lower,
  gradient MSE 31.24% lower. It also softens real snow micrograin; use gentle
  optional strength and verify temporal stability before runtime. Sources:
  [denoiser](../tools/neural_research/denoiser/README.md).
- Photo material codec: actual CC0 Poly Haven 4096² snow/rock/wood RGB, normal,
  roughness; shared supervised patch decoder. 84,000 train/24,000 withheld
  spatial patches. Compared to conventional 1K resize, 64 latent-code normal
  PSNR snow31.41 vs25.36, stone38.36 vs28.02, wood48.95 vs43.80. Visible patch
  seams; lapped variants soften detail. Codec does not generate new surfaces
  from nothing or replace lighting. [Source and caveats](../tools/neural_research/material_codec/README.md).
- Three static game props: exact source meshes 10,010 triangles combined.
  Box-only 36-triangle-equivalent analytic proxies, learned visibility/depth/
  color from 64/16 actual native paired reference views, mean full-composite
  silhouette IoU .584. One authentic reference-photo card per object, six
  triangles total + analytic boxes, .641. Pose-aligned same single image
  without categorical ID .644; neutralizing photo drops .410. Separate 800
  low-shape proxy variant .680, neutralized .564. These are different model
  fits and data selections, not a perfect one-factor ablation. Visible
  melting/texture loss remains unacceptable for ordinary gameplay.
  [Cardboard lab](NEURAL_CARDBOARD_LAB.md).
- Stiffles original animated character: 31-bone authentic original,
  64/16 heldout Full 24.63dB vs no atlas 24.72 vs geometry 22.63; no atlas
  42.6× fewer parameters but fine eyes, fur, brass and face weakened.
  In a *separate* one-photo test with authentic native poses and 44 moving
  analytic shapes replacing 24,504 source render triangles, proxy-only
  silhouette IoU .883, one-photo aligned .885, fixed card .482. Picture
  intervention genuinely affects reconstruction, but the eyes/fur are
  still unacceptable; preserve Astra's original animation/model.
- Honey jar: geometry-first continuous trainable unsigned distance field
  (28³ base + 112³ residual coefficients, source exact 6000 triangles used
  only offline to supervise 2.54M distance labels). Seven unseen views
  mean IoU .973, mean depth difference 7.6mm in source units; literal card
  .782, collision box .534. Quantized int8 field 775KiB, 202KiB one source
  photograph. Real new view reconstructed in an empty directory from
  field + picture + renderer only. Unseen rear material approximate,
  not a genuine photorealistic reconstruction of the back. [Method and
  reproduction](../tools/neural_research/implicit_field/README.md).

## Actual desktop and real-world studies

- Owner RTX4090 rendered 160 unique 512×320 /64-sample native Cycles OptiX
  reference views of the actual game fixture with genuine CC0 4K
  photographic PBR materials. New CUDA model 338117 params, 3500 steps
  in 14.76s GPU fitting (feature capture/preprocessing excluded).
  Identical 32 heldout camera/light composites: original cloudy aligned
  model mean silhouette IoU .6060, PSNR16.03; new RTX model .7373,
  PSNR19.06. Different training sets, same evaluation set.
- Separate learned implicit honey jar material model on actual RTX:
  293731 params, 448000 train/112000 heldout surface rays, 3000 steps
  in 6.49s GPU fitting; actual perspective field mask IoU .91055.
  Same learned field geometry/source photo baseline vs new material:
  heldout union PSNR14.88→22.29, overlap15.45→26.77. Portable exact
  float32 weights, independent tensor-only load and target-free renderer
  were verified. Runtime shader packed separately; no full frame speed claim.
- Six training-identities plus two entirely unseen authentic Google GSO
  scans (each actual 4096² photographed texture) in isolated research,
  converted source records CC BY-SA 4.0 kept outside production.
  Six seen identities novel viewpoints mean silhouette .9561 vs
  literal .7640; shared appearance23.54 vs direct projection22.28dB.
  Two unseen identities, fourteen withheld views, silhouette .8676 vs
  literal .7563, appearance18.73 vs projection17.72dB. Unseen bowl
  .9488/22.52dB; mug .7864/14.93, malformed handle and backside.
  No universal photoreal or rights compatibility claim.
- Tevy actual modeled CC0 mangrove alpha field, 45786 source triangles
  only offline, compressed occupancy3.21MB; seven novel views mean
  silhouette .927, tiny gaps .855, thin recall .819. Refined field
  self-shadow and calibrated bark color improved overlap MAE .0942→.0560,
  same alpha; two additional previously unseen views also improved.
  Poly Haven authentic photographed fern leaf material on modeled native
  fronds, 2384 source triangles, 328414B spatial field; four new views
  silhouette .908 vs card .356, tiny gaps .732 (some fine detail lost).
- Actual native game honey pool optical study, 281 source top vertices,
  cheap 102 closed proxy vertices, physically based synthetic Cycles
  matched teacher (not photographed motion). Genuine select small
  residual MLP 11139 parameters; 10 heldouts PSNR13.33→18.16,
  honey MAE−54.5%, highlight−63.5%, motion delta−17.4%. Remaining
  refraction ghosting and highlight shape error are substantive.
  Actual real honey photo by Bridget Brown / Alabama Extension CC0 used
  for visual amber grading only, not aligned training:
  [source](https://commons.wikimedia.org/wiki/File:Pouring_Honey.jpg).

## Pretrained models

[Official TripoSR](https://github.com/VAST-AI-Research/TripoSR) MIT exact code
and official pinned StabilityAI weights independently ran on actual RTX4090,
one transparent source jar photo only → triplane 0.436s, eight novel views
3.99s, 34195 generated mesh vertices / 68390 triangles, 2.2GB peak CUDA.
Offline asset generator, not a realtime shader, and independent actual
source shape comparison symmetric normalized mean surface distance .06831,
F1@.02 only18.16% (best yaw among24); not acceptable authored asset
replacement. Do not use generative texture/geometry to overwrite source.
More relevant [FrameDiffuser](https://github.com/cgtuebingen/FrameDiffuser)
uses G-buffer channels and previous frames, scene-specific pretrained diffusion
models. Code MIT, published model weight repository did not expose explicit
license metadata at review; no deployment or large download until terms
verified. [NVIDIA Neural Appearance](https://github.com/NVlabs/neuralappearance)
and [RTX Neural Shading SDK](https://github.com/NVIDIA-RTX/RTXNS) are relevant
actual neural material/shader engineering examples, not a pretrained universal
game renderer. Keep conventional geometry, collision and direct appearance
conditioned inference separate from any generative scene-frame experiment.

## Active next steps

- Owner explicitly requests **actual native StumpHome starting hut** side-by-side comparisons with identical camera/light/time; include the exact house, trees, snow and real yard honey jar. Replace only verified supported instances/materials in an opt-in preview, not normal gameplay. The owner's provided paired visual example is the target: photographed winter-forest realism rather than just reshading the existing colors. Same front house/root roof, real Stiffles/Larry, table and honey pot, surrounding pines and track; powdery uneven snow, fine bark/rough thatch/wall details, warm windows, coherent atmospheric light and shadows, believable fur. Preserve deliberate character stylization and all existing placements/UI. The artistic target image is not pixel-aligned supervised capture and must not be presented as actual game output. Build a matched actual native scene teacher/capture and compare it honestly.
- Actual RTX4090 CUDA/OptiX owner desktop verified. Use isolated workspace,
  existing compatible tools, no global installs or edits to normal game/
  save. New 160-camera real GPU source training run; entire camera index
  heldouts, not just repeated light from same pose. No unmeasured FPS claim.
- Owner specifically asks *real world items* for training and trees/honey as
  hard test cases. Genuine real photographs/photogrammetry/structured-light
  scans, source and license/attribution pinned; do not call hand-modeled
  foliage or synthetic physically-based honey a photographed scan.
  Official [Google Scanned Objects](https://research.google/blog/scanned-objects-by-google-research-a-dataset-of-3d-scanned-common-household-items/)
  release is CC BY 4.0; converted archives may explicitly have more restrictive
  CC BY-SA metadata, which must be retained and kept in isolated evaluation
  pending compatibility review. [Poly Haven CC0 license](https://polyhaven.com/license)
  and official [photographic material/photogrammetry explanation](https://docs.polyhaven.com/en/faq).
  Test whole unseen items, not merely new camera angles of known identities.
- Real foliage has alpha holes and thin branches; honey requires plausible
  gross shape, specular/transparent/refraction behavior and motion stability.
  Keep simulation separate from visual inference.
- Explicit device selection is a separate native test and not yet a live GPU
  renderer routing option; authenticated private LAN farm remains future
  work, not a default network service.

## Reproduce offline studies

The source/weights/metrics in `tools/neural_research` are authoring tools,
not included in ordinary game export. The training scripts use the original
isolated workspace layout; reproduce the sibling `neural-shading` directory
with authentic `data_photo_v2`, `data_photo_v2_preview`, `proxy_geometry.json`
and `photographic_teacher` via the photo study's capture/authoring tools in
`tools/neural_shading` / `tools/neural_photo` and recorded source manifest.
Do not mistake the absence of raw 4K captures from the repo for an inference
dependency: trained models and actual game labs have explicit runtime resource
manifests. Preserve original sources and train only from permitted data.
