# Independent Astra Alf, Chef Whiskers and Super Slug native review

Runtime source reviewed: `770bfcaecb5c5831ee8cbfdeee9bb7900df9cee9`. The subsequent `afc58740e9f68f09f8b09502c5553967e00156b0` changed only the work checklist. The NPC/Sfx pitch-floor fix subsequently merged in `1746b6b07ea82e463e12c38656917d86581b4f0f` is separately tested and documented. The three cast runs specifically tested the original Astra NPC source listed below, not the subsequent Sfx-only change.

## Actual native character role scopes

Run sequentially in the synchronized, isolated imported project with Godot 4.8 stable; no source changes, editor import, or full Main traversal:

```sh
godot --headless --fixed-fps 60 -s tests/alf_motion_qa.gd
godot --headless --fixed-fps 60 -s tests/chef_motion_qa.gd
godot --headless --fixed-fps 60 -s tests/super_slug_flight_qa.gd
```

All three exited 0 with no ERROR/WARNING in captured logs.

| Test | Result | Measured evidence and scope |
| --- | --- | --- |
| Alf | 57/57 | 22-joint playable seats and ordinary town NPC, original/playing fitted bodies, 585 fleece roots shared with 0.0 influence difference, normalized weights/seams, face/lip/ear/hoof actions, attack and dodge accents, cue positions and guitar swap/restore, second seat independence and far visual suspension. |
| Chef Whiskers | 68/68 | Actual fitted shell 7,625 welded vertices, 1,358 independent arm triangles. Live rig idle, walk, run, Honey Slap and left/right pounces, fingertip contact trail. |
| Super Slug | 37/37 | Real movement and flight with 9.530590 m vertical climb, final vertical speed 5.0999999; two cape wakes, release, steering, separate grounded seat, teleport cleanup and crawling-form independence. |

## Exact source scope

The synchronized clone's changed runtime source and binary assets were individually verified against Git object IDs by the synchronization operator; these are the actual local hashes read back for this review. These are scoped dependencies, not a claim that an exhaustive current-world checkout/export was tested.

```
806eb787bd23164839233d78c56032765b40a241 assets/models/folk/coat/alf_coat.res
3520b22c0f2ad822465010cc679cda9133013c51 assets/models/folk/coat/alf_hide.res
212d271f9f8fe099bed9239c7939345fe724e6de assets/models/folk/coat/alf_playing_hide.res
88485834bc0d4cbfac230f78c7f5a5d5060263d1 scripts/pet.gd
0ea997e985a4edba208e0ed9fbf84e08eac53436 scripts/npc.gd
0fe2c48609c5de6d5b1da5183867a7d1a5a90b9b scripts/face_pose.gd
2791bfd40a79822e00879b3b4fc2301864ba5539 scripts/far_animation_rest.gd
3cfaa8533cd3ed737f84f237bc2b9fa525cb6720 scripts/honey_slug.gd
5212270d725f739280d0109dd5fc50fd36e7ec80 scripts/props/alf_performance.gd
f77b11dd6814f8e8b00b968b2801c91a92ca6c50 scripts/visual/alf_motion.gd
fff334c44140271f09f53765f3981f1264273b55 scripts/visual/alf_notes.gd
70f54ab9b535876636394c613420bd8e877b3252 scripts/visual/cast_material_motion.gd
bf5a33c082b73fd37aeba270cbf2b0c3cecdeaf2 scripts/visual/chef_motion.gd
cb4ae2d3ace86bb32acead5f373ba0e93dc0e372 scripts/visual/motion_ribbon.gd
600e743e0b568f0dbeb5466fa2804c49a1a56433 scripts/visual/how_fine.gd
0e8d714693a2d8c7fb8aa467feee9d4b363168b9 tests/alf_motion_qa.gd
3edfc590cd63f22d6f517e3c21f9bafa35c75f20 tests/chef_motion_qa.gd
5a930bc354fd4f3cce25ba1cad619a2e6eecd47e tests/super_slug_flight_qa.gd
444198c9d9b4acd88c79c6071fd672093a1c697b tests/cast_performance_qa.gd
```

Manual diff review found no change to the existing Pet detached debug encounter callback's guard (debug-only, no Main, exact allowlisted script resource path). The ordinary Alf special/attack input, timed guitar state, rehearsal quest cue/count, town calming/listener behavior, NPC unload ownership, and existing Super Slug contact/ram gameplay paths remain under their original logic. The new visual hooks bind only actual fitted ordinary Alf/farm roles and preserve old fallback bodies; the far-animation allowlist includes the new cosmetic modifier.

## Independent standalone FX checks

Exact `alf_notes.gd`, `motion_ribbon.gd` and `how_fine.gd` source hashes above were fetched from the connector and matched before running an independent tiny Godot fixture. Both standard and `LIGHT_WORLD=1` passed 47/47 (94 total): actual note mesh pool, reuse and rising cue, independent seats, bounded finite ribbon histories and actual generated mesh surface at 30/60/120/240 Hz, release, teleport and hide cleanup. Anchor positions in this standalone effect scope were synthetic, not actual gameplay input; the separate three role tests validated authored actor attachments and behavior. The independent fixture is not added to production or tests in this evidence-only change.

## Evidence

The five captured logs are included beside this document (SHA256):

- `astra-alf-chef-slug-alf_motion-native.txt`: `7e3e87ee45a57af4984485bbe2ce3d786d8abea81261555a74c7e2f17184c412`.
- `astra-alf-chef-slug-chef_motion-native.txt`: `0c922f88891c08ddc599e87cb8435e8181f564394e35a2bc92a4a844c83524d9`.
- `astra-alf-chef-slug-super_slug_flight-native.txt`: `0979728a0bc4c99502ec3d1648073ea86bcffb3117db7d6e0d92c26af2b68ba4`.
- `astra-alf-chef-slug-fx-standard.txt`: `07da10f86c8b2d2f046dc3b28d580ec42c5cdecf2adb673cb70e398abb014df6`.
- `astra-alf-chef-slug-fx-lite.txt`: `c1e463c159faccf722e3fc0c171feac83fc6ee1318f33d73ed402ddf253d983a`.

Headless native checks establish scope behavior, not final shaded appearance, physical Android/PC/Steam Deck hardware performance, live LAN presentation, full-world traversal, or a complete campaign release. No runtime or test source is modified by this evidence update.
