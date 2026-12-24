# Super Slug — original honey-milk grip, shoulder skin and actual sip motion

Candidate only, **two-file atomic change**: assets/models/folk/super_slug.glb plus scripts/honey_slug.gd. Never transplant the skin patch without its measured collision-free role trajectory. The earlier 08ae1ab… weight-only held candidate improved shoulder influence but regressed bottle/body intersections; this change resolves the actual contact instead. No substitute, no new sound/music, world, roster, save, release changes.

## Original source fidelity

Current original model blob 4fbaa0e8b628ee629f59f57d7820b9cf52b9cf03, current production role baseline cc04d00a4400208d846710cc7c0596705703c9f8. Selected candidate E GLB f1f735bdb57f9a5e72928bba7cdc05f765a247ce and role script c7d21f269f40dcaa41481cdbb1daa12e703c106c. The original 118,196 textured raw rows, 99,994 triangles, 4K source image, complete 42 anatomical bones and 8 skin influences, original UVs, index/position/normal arrays, JSON, skin inverse binds, all non-skin binary bytes and the original mesh bounds remain exact. No change to the cave snail. Genuine bottle core 2,172 welded nodes / 4,892 raw rows remain byte-for-byte original; 516 wrong shoulder seed nodes no longer follow the bottle. Targeted skin repair localized to 9,548 raw shoulder rows / 3,594 welded, bounds [-.372931,.470198,-.078970] to [-.111716,.732062,.234312]. All 42 signed source joint probes nonworsening; total severe source probe count 74,729→68,939.

The held weight-only candidate was followed by a localized inverse-edge-length weighted shoulder-boundary diffusion, using the genuine bottle island as a protected authority. The first smoothing (C) yielded 21 proper intersections in 288 samples, but diagnostic proved exactly four pairs shared original grip source vertex/edge IDs; all lie within .011 source units of the real bottle core, never the separated torso. Locked original grip one-ring (D, geodesic .015 protected) eliminated all 21. It had three early half-flex samples where the same single boundary indexed edge [50675,89175] crossed the relative 1.6× threshold with 7.1–7.5mm stretch. Final E transfers .05 of residual bottle authority into the existing forearm only on same-position raw rows [50674,50675], geodesic .0173 from core. It leaves actual core and known wrong-body seed 89175 untouched. Direct dense local-edge delta confirms no new severe edges and removes all three global per-frame regressions. Six touched triangles checked against all 4,256 source-core triangles at every 288 dense frames: zero new contact. This is localized skin tuning, not remeshing, prop replacement or facial redesign.

## Actual native role trajectory

Original thumb/fingers, milk bottle and fitted glove attachments remain unchanged. Distribute measured local shoulder/upperarm/forearm/hand offsets while preserving existing arm gesture and giving drinking arm precedence over concurrent left-arm flex/stride as sip rises. Forearm still bends >.70 rad (.800 at full sip), right arm/torso/tail/legs/cape keep their existing roles. Original bottle-to-hand relative transform error <1.81e-7 across dense pose cases. Authentic nipple center moves toward the true lip anchor; peak full-sip center spacing now ≤.01903 source units in each case compared with .1546–.1712 prior. Nearest actual geometric surfaces (159 authentic nipple rows versus 145 head/jaw weighted source vertices around lip) separate only .00147–.00209 source units across full-sip cases (~1.5–2.1mm on the normalized one-meter model). Actual Godot 4.8 side/front/three-quarter, rise/full and flex/flight previews reviewed; original fur/scale surface, original bottle label and cape remain.

## Native contact and physical deformation gates (288 actual poses)

Four ages sampled through rise, full sip and return; cases are actual production idle, run, flight and half-flex concurrently. All old/new poses obtained through the real HoneySlug build and pose methods in scoped Godot 4.8, not fabricated offline poses. D/E pose matrices exactly identical; final change affects only the six source triangles and three indexed edges longer than .008 incident on the two corrected raw rows, checked for all 288 cases and exact unaffected-edge parity. Original→final contact pairs:
- Targeted body/shoulder/grip patch (7,914 source faces vs true core): 21,422→0; max per-frame 214→0.
- Broader separated torso (25,891 source faces vs genuine core; excludes intentional lip and adjacent protected core): 26,100→0; max 261→0.
- No per-frame contact regression, even prior seam pairs. Native actual trajectory full sip gap stable even during half-flex.

Whole-mesh dense severe edge count (relative >1.6× on edges longer than .008 source units) and actual physical stretches >.02:
| Concurrent mode | Severe old→final | >.02 old→final | Per-frame severe regression |
|---|---:|---:|---:|
| idle | 10,129→931 | 3,833→9 | 0 |
| run | 10,896→1,721 | 3,825→9 | 0 |
| flight | 21,490→12,297 | 4,049→432 | 0 |
| half-flex | 9,401→1,738 | 2,653→9 | 0 |

E global totals are exact from dense D whole-mesh values plus the E change to exactly those three long indexed edges; everything else is numerically unchanged. Relative peak by mode bounded at ≤2.890 rather than old peaks 7.18–8.40. Remaining other flying cloth/arm/legs and some localized extremes are deliberately reported, not certified globally perfect.

Inherited native QA all passed: original authentic small/large rig 23, prior shoulder 8, prior waist/cape 5, wrist 8, actual bottle and original contact/role 14. The scoped bottle-role test measures skin-only comparisons with the same actual revised pose, not whole old→new trajectory. Selected locked grip stage had shoulder 830→98 severe during sip, flex 220→0, flight 8→0. All exact geometry and fixture gates above; no full world or physical device test was claimed.

## Reproducing and auditing (separate local staging, don't alter original masters)

Tools in tools/rig/super_slug_bottle:
1. Preserve original GLB as source.glb and original production honey_slug.gd from base. Run repair_slug_bottle_leak_no_neck.py source.glb candidate-no-neck.glb; this is held weight-only source, not deployable alone.
2. Run smooth_slug_sip_boundary_locked_grip.py candidate-boundary-d.glb .14 .05 70 1; source and held bytes remain intact.
3. In a separate Godot project with the exact production role, export_corrected.gd/export_dense.gd read SOURCE/POSE_OUTPUT and PREFIX/SHOT_DIR environment values, recording source and revised actual native bones for whole-mesh/contact comparisons. Scene fixture resolves real GLBs; dormant small preload is not used for grown-only pose exporter. Save dense_source.json and dense_boundary_d.json. Run boundary_d_contact_qa.py / boundary_d_stress_qa.py with these two native pose records and output JSON; name whole-mesh output dense_boundary_d_stress.json.
4. Run resolve_single_boundary_edge.py; selects the first measured no-regression transfer (0.05) altering only raw [50674,50675] to candidate-boundary-e.glb. boundary_e_two_row_contact.py verifies local new face contacts across all dense D native poses. final_two_row_source_audit.py source.glb candidate-boundary-e.glb output.json proves original art parity and all source probes.
5. tests/super_slug_bottle_role_qa.gd uses --source and --candidate local original/versioned files, running production HoneySlug actual grown role with original model data. No source archive/share link is needed in Git.
