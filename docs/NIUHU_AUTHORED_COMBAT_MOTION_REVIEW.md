# Niu Hu original native four-motion authoring review (separate derivative)

The original 36-joint Niu Hu locomotion GLTF, native source geometry/8-influence skin, original texture, authored source controls and existing four original clips are untouched. This is a new *separate* `AnimationLibrary` resource (not a renamed preview) containing manually authored time curves on the exact original skeleton, with explicit new contact and expression choreography. **Not attached to any campaign actor, capture, damage, movement AI, device grant, reward, save or realm activation.** The public mirror gate remains false. The original source without the optional reviewed library still fails combat source admission. The gate reports clip/marker coverage when the actual new trusted library and manifest are attached in the isolated native audit; this does NOT certify real gameplay contact, individual combat balance, a capture or rendered visual quality.

Native source GLTF git blob `0f73c569967e179bb220410b14b2555bb7db83cf`; SHA256 `98494cb4105e10f0b129da93f99c8f9a01608b7c1d51a54163131d09f90cfc56`. Original native binary SHA256s `389cc01a7168104e01cd080189305d8f06530b0ec664388a72f33e846bc01996` and `722e87567f6d4d189b92c96a7dbe965a9ced536e69233fb2c612230a51f11360`. No original mesh/import/texture/animation file replaced.

## Authored new motion study

`tools/asset_intake/author_niu_combat_motion_review.gd` samples the authentic measured source Grounded Ready Transition for limb/weight posture (not old Raised Paw Preview), and authors new independently timed curves, anticipation, hold, sudden stamp, recoil unload, source-specific neck/head/jaw reactions, lowered gaze/bow and held-yield breathing/device beats. It records actual native 30 targeted skeleton position/rotation/scale tracks and keys at 30fps plus important authored event times, retaining the original rig/bindings. The retimed paw source foundation and expressive upper-channel rotations were independently refined using actual weighted contact and native triangle-edge constraints (two rejected candidates below).

| Actual new native role | Duration | Changing original bones | New authored choreography |
| --- | ---: | ---: | --- |
| Grounded Paw Stamp Study | 1.80s | 23 | grounded ready → true left forepaw raise and hold → accelerated ground stamp → grounded recover. |
| Recoil Head Check Study | 1.05s | 23 | short actual left paw unload and three-paw support, expressive head and body-weight reaction, replant and settle. |
| Yielding Bow Study | 1.55s | 18 | softened grounded weight and head angle, all four feet remain supported; a bow, not an invented kneel. |
| Talisman Stabilization Breath Study | 1.24s | 8 | exact yielded start/end, restrained actual neck/head/weight response and breath; no implied visible talisman beam or physical capture yet. |

Actual optional trusted manifest `niu_review_motion_manifest.json` records ordered cue seconds: telegraph .14, commit .78, contact_on .94, contact_off 1.10, recover 1.80 for stamp; recoil_peak .16 and settle 1.05; yield_begin .22 and yield_hold 1.55; device_contact .30 and seal_complete 1.24. Last role markers occur at their actual clip end. Only the stamp's physical skin contact and recoil paw unloading have been measured here; device markers are authored beats, not actual talisman collision/use. Attack does not imply area damage before the native physical actor adapter is proven.

## Native measurements, v3 selected

- Real imported original mesh: exact 36 controls, 8 positive influence stream capacity, 180,000 triangles, 848 actual paw sample vertices located from original contact fixture. All four real native clip resources and authored event sequences pass the explicit source gate.
- **1,329 native weighted planted-paw support samples** across the new clips at 60Hz plus event times. Worst sampled floor gap 14.898mm, lateral drift 4.793mm. Stamp left native paw genuinely airborne 120.051mm at commit, floor distance 3.014mm at contact-on and 2.657mm at contact-off. Recoil genuinely unloads the left paw 57.863mm, restores it to 2.657mm floor gap at finish; during intentional left unload, remaining three actual paws remain tested for support. Other grounded motions retain all four sampled supports.
- **61,914 actual weighted skin vertices** with majority contribution from head/jaw/horn/ear controls selected. Max sampled p95 displacement relative each motion's exact starting pose: stamp 181.980mm, recoil 80.623mm, yield 34.165mm, stabilization 22.560mm. Those are actual skin-region movement, not misleading little bone pivot positions, selected by a fixed native bind-influence query; they do not replace a rendered camera review. Thresholds were conservatively set at 50/45/25/18mm for the original ~1.7m fitted model before final retake.
- **36 representative complete native weighted deformation poses**, 516,072 non-tiny original triangle edges/pose, worst ratio 1.403132×, zero sampled >1.6× severe. Includes representative poses throughout all clips and authored stamp contact/commit. This is dense paw support plus representative full-edge survey, not a continuous exhaustive strain guarantee.
- Grounded original ready pose beginning/end handoffs for attack/recoil/yield, yielded pose stabilization beginning/end handoffs: maximum source-local transform difference below .001 (radians/metres). The original raised-start idle is not automatically a grounded combat idle; future actor should hold grounded ready, use a genuinely verified grounded idle, or transition physically.
- Final native Godot 4.8 headless **13/13 exit0, no warnings in final test log**. Generator and some earlier measurement probes completed but produced engine shutdown ObjectDB/resource warnings. Logs retained unchanged.

## Rejected candidates and source refinements

V1 aggressive global neck/head/jaw accents created 4,540 severe sampled edge instances (worst3.316x); rejected, no asset staged. Paw motion/times were physically promising. Native single-bone local-axis full-edge probe checked original source baseline (worst1.33786x, zero severe at grounded endpoint) and individual anatomical rotations; original source foundation f=.22 also zero severe. V2 conservative local axes eliminated all severe edge instances but isolated head-pivot movement was insufficient as expression evidence; rejected. Native visible weighted head/horn region probe verified safe and unsafe anatomical axes; e.g. local head X .10rad gave native >4cm visible p95 and zero sampled severe, .15rad failed, head Y .10rad failed. This informed v3's weighted visible region criterion and actual source-supported recoil unload, plus source-specific grounded bow and small head movement. Former raw rejected QA, single-axis/full-skin and upper-expression logs are preserved; only selected v3 library is staged.

## Reproduction and outstanding gameplay gates

Godot 4.8 (disposable project/test profile). The author writes the new derivative path only; never run as an original GLTF replacement:
```
godot --headless --path . --script res://tools/asset_intake/author_niu_combat_motion_review.gd
godot --headless --path . --script res://tests/niu_combat_motion_review_qa.gd
```
The source-specific optional library and manifest must be loaded explicitly on the authentic native model in review only. No real camera render screenshot was produced. Native body mounting, actual swept attack paw contact with a real player, damage/block/evade windows, actual player-deliberate hit recoil, exact owner/device and yielded state, actual stabilization and persistence, roster balance, multiplayer/stream/hardware validation remain separate gates. The conservative source stamp is a first physically verified authoring study and not a finalized dramatic arsenal or character animation polish.
