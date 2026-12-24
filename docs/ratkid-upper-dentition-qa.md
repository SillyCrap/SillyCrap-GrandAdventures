# Pip / Ratkid — upper dentition attachment, native expression QA

Exact source after curled-tail repair `bdda72d1dea890317f433277fd79aa92ee738f55` → candidate `182f481c6cb0a060168a53f1f90ea072c8c085a9`. Genuine upper-teeth attachment fix, **not complete jaw/head rig rebuild**. Original source art, positions/index/UV/normal/embedded albedo, original 27 joints and eight authored clips, source-tail repair, NPC movement and FacePose code remain untouched. 3,218 changed binary bytes all within the exact JOINTS_0/WEIGHTS_0 skin bufferViews, 316 raw rows / 86 welded source points, same-position seam error0, normalized weight max error4.47e−8, all OTHER than head/jaw source bone contributions bit-identical.

## Actual defect and safe scope

The original actual open mouth was articulated backwards in the source speech range: upper teeth were weighted to the mandible and dropped farther than the actual lower teeth when the jaw was opened. Lower and upper oral shells verified by exact source connectivity, separate lifted paw shell and actual UV/enamel texels. Six lower and 21 actual upper tooth source points measured. Upper enamel head authority .168→.687, their lower-jaw authority removed; current unchanged forearm/wrist contamination remains (upper and lower measured arm authority .313/.715). Existing lower jaw control and its actual source response preserved. All other source weights, including real paws and earlier tail repair, untouched.

A full anatomical upper/lower/forearm transfer and expanded head-shell smooth failed actual source strain gates. Intermediate wider jaw correction passed native edge/FacePose tests but introduced interior oral self-contact; **rejected**. This final narrow upper-dentition correction only transfers existing jaw mass to existing head authority over actual upper teeth and taper around genuine connected muzzle; preserve actual lower oral wall and outer cheeks (previously demonstrated contacts). No replacement face, painted teeth, invented jaw geometry or fake lip-sync.

## Exact verification

- 145 actual native authored and isolated speech-range poses; all 324 isolated signed ±25° source joint direction tests; zero physical-strain regression. Current native source raw pose 136/136 exact bone transforms, prior 8 complete authored clip names/tracks/lengths, source QA **16/16**. Original unrelated whole source peak3.7373, counts6042 severe /5914 physical unchanged; no claim to fix whole-body strain.
- Actual native pure existing jaw at .30rad: original gap movement **−15.139 mm (closes)** → **+3.978 mm (opens)**, actual UV/enamel upper teeth mean drift20.386 mm→0, prior lower tooth mean displacement6.302 mm retained.
- Actual production `FacePose` native `modification_processed` callback, 73 samples per exact original/candidate (fixed 60 FPS fixture), source speech and voice-beat controls actually used, exact native transforms equal, **62/62**. Strongest actual .213rad speaking phase source opening−14.077 mm → −0.388 mm near neutral; actual residual combined head motion/arm leakage remains. No unrelated improvements claimed.
- Actual source triangle contact check across ALL 145 native authored/speech-range samples: changed-face intersection baseline/candidate 1505 /1505, **0 new pair ids**. Actual native modifier speaking 73 samples:100/100, **0 new pair ids**. These count original self-contact around the source fused mesh; not all old intersections repaired.
- Exact current production `scripts/npc.gd` blob `6efe1095f7841042b5816d17be39e81064c4e1b0`; exact current FacePose `80145d08bbae562de24e2b9ac1b5141ad3d6a1dd`; exact actual baked Ratkid gait `b06871642e6825c02b26a5f35b2094c300bac04a`. Actual Pip grounded rope-turn movement and native rig role **10/10** in isolated fixture with unrelated unavailable world services bounded as in the curled-tail source pass. No fully assembled game/device test.
- Matched native Compatibility renders in nine current source rest/opening/act views (front and both oblique). Upper incisors now remain in original muzzle rather than dropping into the open mouth; source goofy face, teeth, paws, eyes, propeller and saliva sculpt retained. Existing arm-leakage / source folds / low-poly sculpt are not solved.

## Reproduce

Use exact source GLB from Git history and absolute paths. NumPy/SciPy/Pillow, Godot4.8.
```sh
godot --headless --path . --script tests/ratkid_mouth_pose_export.gd -- ORIGINAL.glb poses.json
python tools/rig/ratkid_mouth/refine.py ORIGINAL.glb CANDIDATE.glb poses.json
python tools/rig/ratkid_mouth/contact.py ORIGINAL.glb CANDIDATE.glb poses.json
godot --headless --path . --script tests/ratkid_tail_source_qa.gd -- ORIGINAL.glb CANDIDATE.glb
godot --headless --path . --fixed-fps 60 --script tests/ratkid_mouth_speech_qa.gd -- ORIGINAL.glb CANDIDATE.glb actual_speech.json
python tools/rig/ratkid_mouth/contact.py ORIGINAL.glb CANDIDATE.glb actual_speech.json
godot --headless --path . --script tests/ratkid_tail_role_qa.gd
```
The last test loads current model resource. No runtime/gameplay/source clip or release change.