# Mountain of Knives — second scoped native candidate

> **History (December 30):** the owner wants the gates spread out across the world, so this one stands in the hollow behind Frostbite now: gate origin (-106, 165.80, -922), facing west. See [hidden-gates.md](hidden-gates.md). What follows is about its first place.

**No campaign registry, world placement, vegetation changes or activation.** This is a distinct later-route, dramatically elevated side ledge on the narrow western rock corridor between the Pit Coliseum and Mansion's existing secondary approach, not either named destination. It is ~97m from the first Hall of Mirrors candidate, on the opposite (southward) side of the regular road; the first Hall route heads northeast. This is source-native terrain/shape evidence, not assembled Main gameplay/visual proof.

| Datum | Measured result |
|---|---|
| terrain X/Z center | (-100.25,-616.5), native center Y112.28576660 |
| exact detached gate origin | (-100.25,111.79181652,-616.5), yaw195° (=−165°), +Z gate face |
| actual threshold/face test origin | (-100.25,112.30181885,-616.5), yaw195° |
| verified asymmetric return | (-100.2304,111.7791,-618.9381), local x−.65,z2.35 |
| unchanged face height delta | .52278m, .07722m margin below .60 |
| original public approach start | (-89.5,98.0537,-560.0) on actual HighMountain.TRAIL |
| verified native route | 119 samples /70.1516m underlying graph; final exact return included in continuous body route |
| actual gate AABB | native [-4.437099,−.004188,−1.251214], size 8.874689×5.364189×3.191215m |
| native floor footprint relief | .850311m |
| actual native footing samples | 294; nonfloating origin, max .837392m rear/upper embedment; visual finish still needs actual game review |
| major original scatter | **zero exact native triangles intersect** selected gateway and offset return envelope; no tree, rock, drift or terrain moved |

The [site evidence map](asset-audits/knives-site-native-map.png) is reconstructed from actual native triangle-ray samples and source-authored roots, not a live gameplay image.

### Actual site context and discovery

Existing Pit bounds end x−110 (pit_coliseum_plan.gd BOUNDS) and Mansion's existing secondary approach begins x−80 (scary_mansion_plan.gd SECOND_BOUNDS). The selected gate center/footprint and tested walking graph lie in the intervening source terrain, with graph ground points blocked inside those two source site envelopes plus 1m (original public roadway start only). The whole gate is ~57m from any existing public trail center; Pit arena center itself (-160,-644) is farther away. Neither ordinary Pit/Tarot #24 nor Mansion/Tarot #1, or any of the five separate capture locations, is reused. Do not create a new checkpoint, fast travel or map marker. The original snow encounter stretch on the shared road may still run: full Main coexistence test must preserve it. Scope does not assert native loaded architecture outside this surveyed corridor.

The selected entrance's visual face is downhill and its separated traversable approach starts at local x−.65,z2.35, proceeds a hair back to (−.65,2.6) then straight into the central aperture; tested with actual source stairs and StepUp rather than a substitute ramp. An earlier diagonal waypoint trace wedged Stiffles, and is not retained as a pass.

Owner's subtle windy black-smoke hint direction: suggested [floor-sampled irregular visual-only wisp anchors](asset-audits/knives-site-smoke-anchors.json), leading south from regular trail toward gate. First wispy glimpse about 5m from public route start and 8.73m from Hall's first hint. Each anchor 2.12–2.5m lateral from verified route, ≥1.69m from retained major pine/rock roots, actual native floor +.30m. No line of quest markers, names, signs, map pins or collision. Actual wind/fog/sightline and VFX composition remain to be tested in full scene.

### Recovered exact native evidence

Same exact source assets/hashes, survey decoder, mesh generators, and untouched source policies as [Hall survey](HALL_OF_MIRRORS_SITE_SURVEY_DEC27.md). Original MountainRock SHA256 f4a529990cebd6ed3b344cffdfb0288acff387acc299ba16dd2caa18d1f14711, native GLB source hashes as listed there. Actual Gate authoring master SHA256 ad4c42477d78c6033ccb8cffbe8827db31fb8ba2ec90e00e31a691e0df75a9d7, previously proven equivalent to external glTF; exact native collider. Godot 4.8 stable hash 6b1d9928d headless Compatibility.

- Broad local scan of 32,634 source-native footprint/pad combos, 1,833 unique gate volumes; 85 exact major-scatter-clear combinations. 280 actual authored major scatter visual records/40 source-generated mesh variants, real triangle-box clipping, no major geometry omitted in the selected visual envelope other than small non-solid decorative grass/pebbles/litter/dynamic snow which need actual appearance review.
- 62 of 85 zero-overlap candidate transforms passed actual gate bottom support census, unchanged native nine-ray return and face clearance with ≤.54m face-height delta. Selected candidate is the lowest measured nonfloating lower-footing embedment among those robust results, not a guessed location. No policy adjustment.
- 12 actual original terrain meshes, 130 source-native scatter solid shapes, 12 original Strata guard strips. Constrained graph uses source-native root transforms, exact mesh/trunk shape data, actual floor and shape queries, conservative 38° graph (actual source Pet max50°) and quarter-edge checks; 8,570 reachable/10,208 queried. Both actual model-derived collider shapes (Stiffles .9×1.543586×.9, Larry 1.1×1.711789×1.1) traversed native graph/return continuously; **140.04671m and 140.12929m** out and back, **3,831 and 3,835 moves**, zero off-floor frames. Test source boxes/CharacterBody3D use original gravity, 50° floor angle, .6 snap, source StepUp; no actual controlled Pet or production scene.
- Exact detached gate source step surfaces 111.97183 → 112.13183 →112.30182m (.16/.17m rise), actual source DungeonEntryPolicy.inspect_landing before and after collider (9 support samples), face_clear true, in_front true each size, actual gate physical approach/return 129/130 moves and 5/3 original StepUp events, no teleported motion. Native lower support no floating footing with max .83739m lower rear embed, visual appearance not certified.
- [Scatter evidence](asset-audits/knives-site-native-scatter.txt), [actual policy orientation screen](asset-audits/knives-site-native-policy-screen.txt), [exact final route/gate evidence](asset-audits/knives-site-native-route-gate.txt), [candidate JSON](asset-audits/knives-site-native-candidate.json), [policy candidate list](asset-audits/knives-site-policy-candidates.json). Earlier rejected western pocket tight relief scan had zero completely clear orientations until widened to real larger native side ledge; no scattered props were altered.

### Reproduce and remaining gates

Run sh tools/qa/knives_site_survey/run_fixture.sh /absolute/new-fixture /exact/game-repo /exact/HiddenPaifang_StoneStructure.glb. It calls Hall survey's exact source and gate master preparation, extracts native ArrayMesh from original Resource, uses separately staged isolated review scripts and validates final result. Actual Godot source scripts/terrain binary not edited. No new asset or placement, no debug spawn, reward, active campaign scene or release.

Do not populate DungeonCatalog.APPROVED_SITES yet. Need full Main/Pet/runtime stream/visual footing/real actual collision and road/quest/snow encounter coexistence, actual complete Mountain of Knives interior and checkpoint recovery/return, authenticated LAN/online, and device verification. Current evidence only authentic native geometry and model-sized body scope.
