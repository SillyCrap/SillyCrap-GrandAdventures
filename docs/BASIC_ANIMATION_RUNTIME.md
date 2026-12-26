# Basic animation integration, actual runtime (v0.5.2 candidate)

Basic idle/walk only. This is **not** replacement of the existing character meshes, rigs, portraits, run/sprint, jump, attack, cloth, mouth, eye, fidget or story choreography. Astra can refine personality and bespoke actions separately. The existing Blender rig profiles/sources remain useful authoring evidence, not automatically interchangeable production files.

`BasicMotion` (`scripts/basic_motion.gd`) loads only explicitly enrolled model/role payloads and checks model/role, complete native skeleton names/parents/rest transforms, idle/walk lengths, actual animation-root skeleton path, position/rotation-only bone tracks, key count and exact loop seams. Missing/incompatible payload leaves the production library untouched. The native author generates a compact AnimationLibrary **delta** rather than a whole skin or glTF. At actual `Pet._ready`, after all stock character-specific gait setup, it duplicates only `idle` and `walk`, replacing only explicitly authored tracks; every other action is the original resource object, and every unselected key in both basic clips is retained. Players/puppets share the immutable library, but never skeleton pose state. No extra per-frame rig work. Each future role/model must be approved independently; unknown assets are not automatically enrolled.

## Actual Larry playable (approved by local native QA)

Original source `assets/models/larry.glb`, 32 production joints with stock imported scale 0.76236099295413 of the Blender derivative. Blender source candidate `larry_contact_walk.glb`, SHA-256 `b9c3d3b89f6d2fae8b3489952af79aa0002dfa6c53ab70c3dcd5cb302d171a27`, 33 joints (one wrapper root + renamed source_root and leg joints). The native author collapses only that extra wrapper, maps semantic torso/leg labels back to production names, proves same ancestry and proportional rest including exact scale, then samples the actual Blender Actions through Godot GLTFDocument/AnimationPlayer, applying local rest deltas in the original rig. Maximum mapped rest transform error 0.000001751. Rotation/position subset excludes face, eyelid and oral bones; these have distinct production binds. Original cloth, scarf skin, ears/mug/face and procedural channels remain unchanged. The generic candidate's diagonal pattern was **not** used directly: original Larry has a lateral four-beat contact lag; phase-index the existing native candidate leg curves to preserve it. Retain stock clip lengths (idle 3.79166675s; walk 1.375s) and original locomotion cadence. Idle changes only five torso/head/tail controls and retains original stance. Runtime file `animations/basic/playable_larry.res`, native ResourceSaver-compressed 20,775 bytes, SHA-256 `9e167a4b6af539caf96798ff20c6f3b1cebe4d76306e39659184d0a803098af2`.

Actual original weighted-pads at native Pet fit floor -0.725398m, 160 samples/loop:

| Metric | Original production | Mapped basic |
|---|---:|---:|
| Maximum walk ground contact error (m) | .0078305 | .00769186 |
| Minimum walk swing clearance (m) | .0590891 | .0638873 |
| Lateral hind-to-fore touchdown lag (cycle, left/right) | .10/.10 | .075/.10625 |
| Maximum idle ground contact error (m) | .00135195 | .00167626 |
| Minimum idle pad motion range (m) | .00185287 | .00871891 |

Native author original-Pet QA 80/80 (Godot 4.8 official), including exact 30 non-basic action resource identities. Runtime scoped QA 155/155, exit 0, no errors: actual Pet creation loads the correct profile; two Larry instances use one replacement library and separate skeletons; Stiffles remains independent; wrong rig and NPC role refused; exact non-basic resource and unselected keys; original scarf solver; actual physically grounded local pair; existing `_animate` selects walk/run/scoot/glide/idle; actual `_puppet_step` uses same wire animation name without shared pose. This is a scoped real runtime test, not whole-world or live LAN hardware certification. No visual mesh/skin modification or `.godot/`/`.import` editing.

Reproduce with the named reviewed candidate available locally (not committed as a duplicate mesh):

```bash
godot --headless --path . --script tools/rig/author_basic_larry.gd -- /absolute/path/larry_contact_walk.glb /absolute/new/output/playable_larry.res
godot --headless --path . --script tests/basic_motion_qa.gd
```

Use fresh disposable XDG data/config/cache for QA. Author tool runs the original Pet setup and captures the original role library before `_ready` so it is also reproducible after the runtime hook. Do not replace the exact runtime asset with a candidate if it fails the original rig, contact, clip/path, or action-identity tests. Other character profiles remain pending explicit enrolled native QA; existing stock idle/walk continues until verified. Character-specific movement systems (e.g. Casey upgraded playable rig, Carl jump, Walter wing dynamics, Stiffles contact, Cheeks/chef specials, HoneySlug procedural, snow/flight/cinematic actors) must be integrated in their own role and maintain their original behavior.


## Actual ordinary Yak (Moo Shu) — native runtime

Only the ordinary NPC model key `yak` is enrolled, never a playable or Tarot role. Source and authored placement remain unchanged, including Moo Shu's existing stationary routine (`roam=0`). Original rig 18 joints, reviewed Blender candidate SHA-256 `e603ec65ccede19bd0be2cb2051b4a5259743bb06846cb52f13770df4bd70c42` (one extra wrapper; maximum native mapped rest error 4.005e-6). Native original-role author confirms 80/80, weighted soles sampled through actual original skin; idle head, neck and tail only, identical foot contact to stock. Walk retains original cadence and leg articulation, minimum 1.5 cm sole support fraction improves 54.17% → 85.83%; minimum swing lift .02856 → .02949 m; maximum contact error .00407 → .00497 m. Native delta `animations/basic/npc_yak.res`, 29,629 B, SHA-256 `809fb43ec0336917f5a1af1b4d6770e6d00d5e7922e1e7c6c8d16525d37f724a`. No mesh/texture/bind change.

Actual `Npc.setup` applies the guarded role delta after the original `CharacterWalk.apply`; a mutex protects shared replacement library creation. Actual two NPC instances use independent skeletons; all unselected keys and other actions retained; canonical authored placement/state/roam unchanged; explicit native walk/idle/run/act and existing network puppet animation selector verified. Native NPC runtime **83/83**, existing Larry native regression **155/155**, both exit 0. These are scoped actual Godot tests with exact production NPC/Pet/folk/CharacterWalk sources; not a full-world route or network hardware claim.

```bash
godot --headless --path . --script tools/rig/author_basic_npc.gd -- /absolute/path/to/reviewed_yak.glb tools/rig/basic_npc_yak_profile.json /absolute/new/output/npc_yak.res
godot --headless --path . --script tests/basic_npc_motion_qa.gd
godot --headless --path . --script tests/basic_motion_qa.gd
```

Use fresh disposable XDG data/config/cache. Rat and Bear remain candidates until their own exact native authoring and runtime checks pass. Tarot roster remains separate per owner clarification.

### Ordinary adult Rat and folk Bear remain review-only
Native original source paths and Git blobs verified: `assets/models/folk/rat.glb` 471254a902f341fa41c422ee69e5a694b20cb37e and `assets/models/folk/bear.glb` 527fafa012b8f15049703521692609c2449e4c03. No child/adult or Tarot identity mixing. Author now resolves a real existing animation track to the exact target Skeleton3D even when the stock clip omits a root track. Yak reauthor still 80/80 and measured values identical; keep previously verified deployed byte stream (new Godot serialization produces different bytes). Adult Rat review candidate exact SHA in `basic_npc_rat_review_profile.json` improved walk contact .05271 → .03109 m and support fraction .175 → .5333, but clearance .08226 → .05837 m and support missed the preset gates (101/103). Folk Bear review candidate SHA in `basic_npc_bear_review_profile.json` improved contact .01694 → .000304 m and support .40 → .8333, but clearance .15240 → .02973 m missed the preset clearance gate (86/87; cleanup warning logged). Both idle contact unchanged. These are review findings, NOT approved new runtime clips, no .res exported for either. Revisit species-specific swing height, actual full sole and visual motion before enrollment; do not lower the gate just to replace working stock basics. No source meshes or original combat/sleep actions changed.

## Dec 26 — Rusty, ordinary adult Rat (post-v0.5.2)

Enrolled the existing verified native Blender contact retake, not the older structural rig candidate. Actual Blender GLB SHA-256 `b8a6922753f0bf580390e869277fb2bd3c9b7cc78d2398d0460a1aaac7176ae2`, produced via `tools/blender/plant_biped_tail.py` and the measured rat profile. Fresh native Blender: 28 fitted controls, 8,473 original triangles, zero unweighted, 90 exact sampled frames with zero severe deformation, exact loop/root, original texture and three-joint tail. Actual original gameplay skeleton: 27 controls, max rest-map error 5.49e-6. Verified the earlier runtime test used the *older* structural GLB (cbfaf12d), not this contact retake.

**Corrected clearance measurement:** peak swing height must be measured relative to the actual rest floor, not peak-to-peak motion from a penetrated stance. `hi-floor_y` fixes the measurement; the previous `hi-lo` rewarded penetration of the stock foot. All thresholds and contact/stance criteria remain unchanged. The genuine stock minimum bilateral clearance is 34.51 mm, candidate 33.68 mm, within original 4 mm tolerance. Worst contact error improves 52.71 mm to 0.386 mm; stance support rises 17.5% to 75.83%; idle contact unchanged. A higher-step Blender experiment was rejected for four severe deformations, not deployed. The new resource changes only allowlisted basic tracks and retains original actions and equipment.

Native actual author 104/104, actual original NPC setup/selection and network puppet (Rat and Yak) 191/191, playable Larry regression 155/155; all exit 0. Exact compressed native delta `animations/basic/npc_rat.res`, 37,224 bytes, SHA-256 `c70c898ca0a020d5f3d0ec10b4f0b9e8b593b6859165090fbc57777ff1fe35f1`. This is post-release main only; v0.5.2 is unchanged. The Bear remains review-only; its real clearance remains substantially lower than original. No Tarot or RatKid changes.
