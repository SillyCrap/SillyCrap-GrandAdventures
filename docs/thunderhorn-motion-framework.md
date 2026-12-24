# Thunderhorn – grounded source motion and developer storyboard hooks

**Development preview only.** The owner clarified that Dot provides the playable framework/storyboard; Astra will overhaul animation and story later. This pass supplies replaceable, source-specific motion and event contracts, not final approved campaign choreography, capture rules, rewards or beast combat.

## Authentic source
The separate `assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig/thunderhorn_bellwraith_motion.gltf` uses the actual owner-supplied ram sculpt, 179,826 triangles, original 2K texture, UVs, normals, exact original bind and the same 24 anatomically fitted controls. The original static resource and first-pass rig/motion are untouched. The new derivative references original geometry/texture/bind bytes and contains separate source-local eight-influence weight buffers fitted for the new poses. The two older "Idle Vigil" and "Listening Preview" clips remain available. Fused horns, ropes, bell plate, saddle and outer ears are not claimed as separately rigged assets.

The original diagonal sculpt's fore sole minima were ~71mm and ~95mm above its lowest hind hoof; the new source-specific stance compensates using two-link IK and distinct anatomical knee planes, with wrist/pastern and hoof orientation fitted per actual foot. Native corrected sole minima differ by only ~2.1mm; native stance drift below 2mm on sampled planted soles. The warning stomp lifts the actual near fore hoof by ~113.7mm. Each role uses the real articulated body, neck, head, legs and tail in response to its source anatomy and mass.

| Role | Native clip | Length | Practical purpose |
|---|---|---:|---|
| idle | Thunderhorn — Heavy Vigil | 3.2s | planted weight shift and watchful breathing |
| action | Thunderhorn — Warning Stomp | 1.6s | near fore hoof anticipation, lift, contact and settle |
| attack | Thunderhorn — Horn Sweep | 1.6s | winding neck/horn preview with grounded body transfer |
| hit | Thunderhorn — Ram Recoil | 1.05s | tested ram response with real neck/body recoil |
| yield | Thunderhorn — Yielding Kneel | 1.8s | yielding/crouched four-hoof hold, not a literal death or claim of knee-ground contact |
| listen | Thunderhorn — Listening Preview | original | preserved previous restrained source motion |

The actual native max displacement from grounded stance on sampled poses is 54.7mm (vigil), 130.0mm (stomp), 318.9mm (sweep), 301.5mm (recoil), 269.0mm (yield).

## Replaceable private framework for Astra
`scripts/dev_dimension_beast_actor.gd` exposes the catalog's actual clip role and event map and adds `motion_started(role)`, `motion_event(role, marker)`, and `start_attack_preview()`. The latter explicitly rehearses warning → sweep → idle. Native playback time drives sorted one-shot events, and advancement or repeated ticks cannot repeat a marker. It is not an automatic world battle. Both motion and timing can be replaced together in the source-specific catalog when Astra authors final clips.

| Role | Marker times (seconds) |
|---|---|
| action | warning_anticipation .15; hoof_lift .50; stomp_contact .94; settle 1.23 |
| attack | horn_windup .18; horn_sweep .86; recover 1.20 |
| hit | recoil_peak .18; recover .82 |
| yield | kneel_begin .08; kneel_complete 1.44 |

The existing real local Pet ram authorization/gesture/seat checks remain unchanged. An accepted ram interrupts the optional warning/sweep rehearsal. Nonfinal hits use source recoil; last verified hit disables the test body collision and plays/holds the yielding pose. Other beasts retain existing source previews and fallback behaviors. Every marker is a **preview-only event**, never itself applies player damage, teleports, grants loot, captures a campaign creature, changes Tarot ownership, or writes a save. The development-only capture demonstration remains single-use at private practice health zero, authorized bound player and nearby clear sight. No full campaign health/capture rule was invented.

## Tests and limits
- Dense source CPU QA (actual welded source, 82,105 positions / 261,992 unique edges, every second animation key at 30Hz plus final): all five clips zero physical incidences beyond both 1.6x stretch and 9mm growth. Short-edge residual ratios remain (worst across clips 2.95x, but below 9mm growth). No claim of perfect arbitrary extremes or every interpolation.
- Godot 4.8 actual source native import and deformation QA: **36/36**, real 24 joints, original triangle count and material reference, eight normalized skin influences (max error .000106844), original rest inverse bind error ~.0001164m, actual planted contacts/ground and clip motion, all five native samples zero physical incidences beyond both 1.6x and 9mm.
- Native dev actor regression **143/143** includes all five creatures, existing physical Pet contact, exact local seat authority, warning→sweep seven ordered marker events once, hit interruption, yielding hold, private health and state invariance. Five real Game wallets, Tarot ownership and checkpoints unchanged.
- Actual Godot-skinned front/three-quarter/side source vertices with original texture were visually inspected at representative native motion marks using CPU diagnostics. The visual remains source-faithful with genuine leg and head differences; not a final movie/full-world or platform playtest. No source geometry, texture or new canonical face/ear/bell meshes were fabricated.
- The animation-only native test completes all checks; environment showed a teardown-only object/resource warning after the test result, not a failed source deformation or import check. Full integrated world and devices are independent.

## Reproduce or replace
Install Python numpy/scipy; from repo root choose a fresh output directory. Start from the existing untouched `rig/thunderhorn_bellwraith_rig.gltf` and external buffers. The first training range is deliberately broader, to identify actual source-local strained regions.

```sh
R=assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig
O=/tmp/thunderhorn-motion-work
python tools/character_rigs/animate_thunderhorn.py "$R" "$O" .78 1.0
python tools/character_rigs/refit_thunderhorn_motion_skin.py "$O"
python tools/character_rigs/polish_thunderhorn_motion_skin.py "$O"
cp "$O/fitted_weights_polished.npz" "$O/fitted_weights.npz"
python tools/character_rigs/animate_thunderhorn.py "$R" "$O" .72 .73
# Review generated motion audit JSON and only then install the motion glTF/bins.
godot --headless --editor --path . --import
godot --headless --path . --script tests/thunderhorn_motion_native_qa.gd
godot --headless --path . --script tests/dev_dimension_beast_actor_qa.gd
```

Keep the original master and first-pass assets. No release created.
