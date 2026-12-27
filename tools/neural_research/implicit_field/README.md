# Authentic golden honey jar: learned continuous 3D implicit-field proof

An isolated geometry-first study, no game or rig changes. Source: authenticated original honey jar GLB git blob c9cb1b6febcd71fb7a84137018d15db873dabf1f (8,962 mesh vertices / 6,000 triangles). Original material and UV texture are used exclusively in *offline* Cycles target generation. Source geometry is normalized around a box transform at offline fitting.

Rather than regressing an independent pixel and alpha for each camera, a shared continuous **unsigned distance field** is fitted to exact original triangle-distance labels. The source has unreliable sign near non-watertight surfaces; initial signed nearest-normal field produced spurious isolated zero surfaces and was not selected. The final model is a trainable spatial lattice, not an MLP radiance network: 28^3 base + 112^3 residual coefficients optimized by diagonal-preconditioned least-squares over independently sampled 128^3 grid distances plus 440,000 random near-surface/uniform queries. The field is interpolated continuously and raymarched through an analytic local collision box. Sub-voxel local distance minimization improves first-surface depth. The same field is used from every camera orientation; no original render triangles, learned 2D masks, hidden depth atlas, UVs or mesh connectivity at invocation.

The single reference picture is an actual native PBR Cycles render with material unchanged, at azimuth0°/elevation15°. No additional photo is loaded in inference. Actual predicted hit points are projected to this sole flat photo, and visibility is checked against a new raymarched reference field depth (not teacher depth). Where the reference does not cover the actual surface, a softly smoothed row-average color derived from the photo and simple estimated geometric lighting provide an explicitly approximate fallback. No learned backside color is inferred. Fine engraving, textures, reflection and surface normals remain imperfect; a true material network with view-consistent supervision could improve them. Direct-lit source reference is not a 4K material study.

Seven unseen camera orientations after geometry fitting are evaluated against actual BVH triangle first hits plus separately ray-traced native PBR target photographs. These views are only evaluation data, not used in fitting or runtime inference. Quantized field is a separate compression experiment; no speed, GPU, or performance conclusions were measured. A 3D-consistent field shape is conceptually different from per-ray RGB/alpha regressions; this is not a production neural renderer.

## Reproduce
From this directory:
- `blender -b -t 2 --python capture_teacher.py -- /path/to/original/honey_jar.glb`
- `blender -b -t 6 --python capture_pbr_photo.py -- /path/to/original/honey_jar.glb`
- `cp pbr_teacher_00.png reference_card.png`
- `OPENBLAS_NUM_THREADS=2 python fit_field.py`
- `python evaluate.py`
- `python quantize_field.py`

Standalone inference needs only `render_field.py`, `learned_implicit_field.npz` (or its int8 variant), `reference_card.png`, NumPy, SciPy and Pillow. Example:
`python render_field.py --az 195 --el 8 --size 384 --out /tmp/new-view.png --quantized`.
No source teacher file opened on this path.

See `heldout_metrics.json`, `quantized_metrics.json`, `Honey-Jar-Implicit-Field-Comparison.jpg`, and transparent `field_01.png` through `field_07.png` for actual evidence.
