# Live Bee Cave turtle — articulated sleeper, structural shell preserved

The original upside-down traveler is a 16,006-vertex, 10,348-triangle fused
scan with four raised reptilian feet, extended neck/head, jaw, painted
cloth, lanterns and a broad load-bearing shell. The new `turtle_rigged.glb`
keeps every original position, normal, UV, triangle and material texture
unchanged, while adding a 17-joint weighted skeleton for the neck/head/jaw
and all four upper/lower/claw limb chains. The original GLB remains as fallback.
The separately baked distant cloud-turtle impostor is not a live creature
and is untouched.

The shell bone remains rigid; the protected central belly/court vertices
are exclusively Shell-weighted, while feet/neck move gently. The old cave
artwork-scale breathing/rocking and the independent standing collider,
Queen's court, stairs, basin, water and textiles stay as authored. A localized
visual modifier only rotates the weighted sleeping joints.

Rebuild:
```
python tools/rig/build_turtle_rig.py assets/models/props/turtle.glb assets/models/props/turtle_rigged.glb
```

Native Godot 4.8 inspection: five checks passed (17 skin bindings, weighted
mesh, rigid Shell in rest/breath/stronger limb pose), nine front/side/rear
captures inspected. Actual full Main reached four checks (live turtle
selection, modifier, rigid central skin, original collider) but a concurrent
memory-pressure termination prevented the remaining checks in that run.
A separate lightweight production-cavern fixture then passed all seven
checks: calls the actual `Valley._cavern()` builder, verifies the new live
skin and modifier, checks more than 1,000 central vertices have only Shell
influence, checks original independent standing cylinder, stands actual
Stiffles and Larry Pet collision bodies on the court using their normal
move_and_slide support, verifies live head/limb rotation and unchanged
Shell/standing platform transform.

```
godot --headless --path . --fixed-fps 60 --script res://tests/sleeping_turtle_rig_qa.gd
```

This is a source-preserving animation-preparation and live localized motion
pass, not a remesh or a full mine-to-Queen route regression.

## Clean source review — authentic cave turtle and Mountain Snail (no asset edits)

These are real localized native-role checks, not a final all-characters certification or reason to edit unaffected original art. Exact current source snapshots were recovered and hashes verified; no source GLB, role script, gameplay, material or layout edits. Existing broad signed synthetic source screens remain recorded separately.

- **Live cave turtle** `6fb7ab45a9e2c893fdbdc257d9fa0b1aa43974bb`, actual SleepingTurtleMotion `9fd62ff11ac18fa2d92dab85d9ba75bbb4fd8cb9`: 96 native source matrix samples at 1.357s intervals over 128.915s, exact authored overturned sleeper (not running/swimming). All 23,156 indexed source edges >.008m sampled, maximum stretch 1.09249×; zero >1.6× instances. 2,160 central court rows 100% original Shell authority. [Actual five-view native render review](../tools/rig/qa/evidence/turtle-sleeping-role-review.jpg) shows original face, tongue, four limbs, lanterns, textile and shell intact with authored movement. Full cavern/hero collider playthrough not repeated; prior scoped 7/7 retained. No actual deformation warranting a new edit.
- **Owner-original Mountain Snail (not Super Slug)** `901b087c0e76298110aa8d3544a3fbed45cb4572`, actual small-form HoneySlug `cc04d00a4400208d846710cc7c0596705703c9f8`: 96 native source matrices (24 idle/72 full speed, 0–8.645s), all 181,064 indexed source edges >.008m, maximum stretch 1.45825×; zero >1.6× instances. 22,934 upper shell and 10,552 roof sample rows retain 100% original shell authority. [Actual native model five-view review](../tools/rig/qa/evidence/mountain-snail-role-review.jpg) retains original roof, shell, bags, cloth, eye stalks, mouth and digits. Exact small-class source loaded with dormant other-form preload represented by unused empty test PackedScene; no Super Slug or ring quest/progression/world/physical-device certification. No actual deformation warranting speculative retopology or source edits.
- Reproduce with [turtle export](../tools/rig/qa/export_turtle_sleeping_role_review.gd), [snail export](../tools/rig/qa/export_mountain_snail_role_review.gd), [exact source metric script](../tools/rig/qa/role_review_metrics.py), [turtle native matrices](../tools/rig/qa/evidence/turtle-native-sleeping-poses.json.gz) and [snail native matrices](../tools/rig/qa/evidence/mountain-snail-native-crawl-poses.json.gz). Source hashes are enforced and both reviewed clean role scopes have exact native pose evidence. No release.
