# Tarot #7 — Cinder-Draught Casey (Reversed)
Status: corrupt Tarot candidate for framework/animation review. Not a replacement for ordinary Casey; no live boss enrollment, story activation, effects, gameplay attacks, or release. The existing game Tarot #7 card explicitly labels Cinder-Draught Casey Reversed and depicts the dark armored horse; authentic source identity agrees.

## Original source provenance
Owner-provided Drive archive `Cinder-Draught Casey_Meshy_AI_2026-12-24_20c49d.obj` (ZIP content), 73,434,935 bytes. SHA256 `6a987c6fe520b6dfb5ac9c534ef1a5e9b234f2b1af9f70e84ea465907e3f69d7` matches source metadata. Source OBJ SHA256 `d79f630bfbb7b3b9837159536fa15b65acaf4d3e18cf2ff25b460a655089a76f`, original 2048×2048 PNG SHA256 `868385487cb463a521d6677663dbe80e0dcae05d33160c76d7cdfa5f1c37304c`. Source 842,321 vertices / 1,685,814 triangles, single connected component. The sculpted harness, hanging tack, reins, mane, and tail are genuinely fused to body. No destructive cuts or guessed prop separation; exact original archive remains preserved in the owner's Drive. All material and UV information retained by derivative, no added/replaced texture.

## Native rig and motion
Blender 4.3.2, measured OBJ +Z forward Y-up mapped to Blender -Y forward Z-up. Grounded body at actual hoof sole. UV-preserving 300,000 triangle derivative, 149,414 pre-export vertices, 226,009 seam-duplicated native imported vertices. 49 actual anatomy-fitted lowercase joints based on inspected front/side orthographic source bounds: root/pelvis/segmented spine/chest, three neck joints, genuine head/jaw/ears, four complete leg chains (fore scapula/humerus/forearm/cannon/pastern/hoof; hind thigh/shin/hock-cannon/pastern/hoof), reins/hanging tack, mane and four tail joints. Automatic weights succeeded, no missing weights; 16 topology-weighted diffusion passes and normalized glTF 8-influence cap. Source remains unmodified.
Two procedural 30fps loops in place: `idle` frames 1–60 and `walk` 1–30. Exact named unmuted NLA tracks with Bezier keys. Idle adds subtle breathing, gentle neck/head/ear/mane/tail motion. Walk uses user-requested diagonal pairs, articulated joint motion and analytic sagittal distal IK baked into normal FK keys (no runtime constraints). A short pelvis compression and 2-cycle bounce allow hoof placement; no root forward translation. This is a paired-diagonal procedural cycle, not final character acting or a realistic four-beat equine gait.

## Verified candidate results
- Autonomous weighting completed successfully; zero unweighted native vertices. Blender reimport max sum error 1.59e−7, Godot max 1.07e−4. Native 8-influence arrays verified.
- Same original PNG embedded **byte-exact** and pixel-exact.
- Both deformed endpoints exactly equal (0.0m maximum vertex delta). All 26 sampled poses no edge stretching over 2× (maximum walk ratio 1.972; 99th percentile ≤1.144).
- Actual four hoof surface regions measured from geometry, not pivot locations. Peak swing ~7.3–7.6cm; stance floor sample range approximately −0.64mm to +1.81mm. Alternating diagonal pairs observed and positive lift/negative/positive stride sampled. This is geometry/pose QA, not full-world contact or controller validation.
- Godot 4.8 direct GLTFDocument 26/26 for skeleton, limbs, clips, pose changes, loop endpoints and normalized weights; no imported game files touched. CPU-rendered textured three-view review in bundle.

## Reproduce
Unzip original source folder in the actor output directory. Run:
```
blender --background --factory-startup --python rig_character.py -- --input /path/to/Meshy_AI_Cinder_Draught_Casey_20261224_texture.obj --output /path/to/tarot_07_cinder_draught_casey_rigged.glb
```
Exact inspected OBJ hash and dimensions are mandatory; default 300K triangle derivative. Leave original master archive unchanged. Run from candidate output directory (matching unzipped source subdir beside scripts):
```
blender --background --factory-startup --python verify_casey.py
blender --background --factory-startup --python render_preview.py -- /absolute/path/to/output
godot --headless --path /absolute/path/to/output/native-qa -s verify.gd
```
No hand editing GLB or Godot .import/.godot files. Actual boss attacks, fire and dimensional effects suggested by card art, refined reins/cloth dynamics and enemy mechanics remain future development.
Exact final candidate GLB SHA256 `bfddf9ff94f37bb2b03a8f3816ea61c427cb91f4d7f8d782e3201a2d08f9a447`.

## Persistent handoff
Verified candidate ZIP saved in the owner's Library as `Tarot-07-Cinder-Draught-Casey-Candidate.zip` (18,432,750 bytes, SHA256 `353efee78838d982086230369b59c9aa5512979cdc1a4957a911e998aa0651c5`), separate actual render as `Tarot-07-Cinder-Draught-Casey-Preview.png`. Binary is not tracked here because the large binary cannot be delivered directly through the current connector; restore the exact checksum-verified candidate into the game only after runtime approval. Ordinary Casey remains intact.
