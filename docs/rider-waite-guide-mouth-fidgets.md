# Rider–Waite guides: source-specific facial gestures and fidgets

**Status:** second independent native animation variant, not live world placement. Existing authentic static and first-pass idle assets remain untouched. This prepares real guide models for later interaction; the full assembled Mansion route test and production guide integration are still pending. No new quest mechanics, capture mechanic, or story dialogue was added.

## Assets and anatomy
- `assets/models/folk/marty_mcfly_temporal_drifter_face_fidget.gltf` — 27 weighted controls. The inspected actual source has two sculpted protruding mouth mandibles under the lower mouth plate. Four specific root and tip controls (`mandible.L/.R`, `mandible_tip.L/.R`) add genuine small articulated mouth movements. All four original independent wings and weighted arm controls remain. No compound-eye eyelids were invented.
- `assets/models/folk/professor_chan_temporal_molter_face_fidget.gltf` — 39 weighted controls. The actual source has a recessed open mouth with upper and lower tooth rows, lower lip and chin. A localized `jaw` child adds restrained lower-mouth articulation; upper mouth, goggles, whiskers and compound eyes retain the original source geometry. His four arms, two antennae/tips, folded wings, coat, abdomen and scanner/scroll hand-contact controls remain; original props are preserved while the upper hand/forearm fidget is deliberately restrained.
- Both variants retain the existing original authentic static geometry, exact positions/normals/UV/indices and unchanged 2048×2048 original texture in shared standard glTF buffers. Only new skin and clip binary resources are added; previous `_rigged.gltf` idle variants are preserved separately. These are ordinary glTF scenes, no custom binary assembler.
- Each retains the original native `idle` clip and adds `mouth_gesture` (small actual local skeletal movement, **not phoneme lip-sync**), and `fidget` (species-appropriate head/antenna/wing/forearm and restrained mouth motion, no generic body squash).

## Verified native evidence

`tests/rider_waite_guide_face_fidget_qa.gd` is the actual Godot 4.8 mesh/skeleton/skin/AnimationPlayer test. Each of three clips was evaluated at 13 native pose samples, checking all actual weighted triangle edges. Native OpenGL Compatibility rendered source/neutral, moving full-body fidget and actual close-up neutral/mouth pose. The original source facial silhouette and props were visually reviewed.

| Guide | Native bones | Severe edge violations over all 39 sampled frames (>1.6×/<.6×) | Isolated mouth motion | Protected-eye motion in isolated mouth clip | Neutral full-body mean RGB delta /255 | Changed fidget / mouth closeup pixels (RGB sum >6) |
|---|---:|---:|---:|---:|---:|---:|
| Marty | 27 | 0 | .002032 m | .00000507 m | .0404 | 55,438 / 6,307 |
| Professor | 39 | 0 | .002876 m | 0 m | .0926 | 93,187 / 13,871 |

Marty actual native idle range .850–1.181, mouth .805–1.179, fidget .838–1.172. Professor idle .835–1.175, mouth .828–1.266, fidget .692–1.235. Both exact mesh neutral source alignment remains under .0001m. Native face test outputs screenshots to user data; headless verifies native actual deformed geometry/clip samples, non-headless Compatibility also compares render pixels. These are deliberately scoped restrained gestures, not a full facial rig, lip-sync engine, or all expression/gait claim.

## Walking remains withheld

A source-foot connectivity and fitted IK walk trial for Marty identified his actual asymmetrical lower components (6,662/6,651 vertices), improved exact planted source sole travel to under .000001m error, and removed excessive stretching (latest worst 1.257×). However 103 localized knee compression samples remain below .6× (minimum .436), so the trial walk is deliberately not promoted with this facial candidate. Do not substitute generic swaying for a walking clip; continue bounded knee weight/pose repair and native planted contacts before accepting locomotion. Professor's motion needs corresponding actual folded-wing/coat/leg separation and source-foot verification. Existing guide placement/information role and full Main route verification remain separate pending tasks.

## Reproduce and review

Original source archive names/hashes and preparation are in `docs/rider-waite-guide-asset-intake.md`; idle source/rig preparation in `docs/rider-waite-guide-idle-rigs.md`. `tools/rig/rider_waite_guides/rig_face_fidget.py` runs against the locally retained exact `<id>_first_pass_rig.blend` from the previous verified pass, not a stock model. `externalize_face_fidget.py` uses `staged_native/` original static glTF resources and exports `staged_face_fidget/`. Native regression:
```sh
godot --headless --path . --script tests/rider_waite_guide_face_fidget_qa.gd -- marty_mcfly_temporal_drifter
godot --headless --path . --script tests/rider_waite_guide_face_fidget_qa.gd -- professor_chan_temporal_molter
```
Run without headless under Compatibility at 720×720 to validate actual render comparisons. No production spawn change is included.
