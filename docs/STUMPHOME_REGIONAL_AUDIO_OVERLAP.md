# StumpHome kettle and forest ambience separation

Investigation of frozen release 0.5.8.1, commit `1692e0eea736c436994fda2361baccf28ed0ef86`.

The shared checkpoint's recorded simmer is not the only spatial emitter in the home yard. `RegionalAmbience.ANCHORS["hut"][0]` was directly over the kettle, 1.28 m from the bowl source. Its bed contains recorded wind and generated high-frequency turbulence with intermittent branch cracks (`tools/audio/compose_regional_ambience.py`), plus a separate sparse branch detail. The old 13 m unity distance amplified that sound at the kettle, with an uncapped close maximum, a 44 m reach and final bed gain -13 dB. Its sizzle and crackles can be mistaken for kettle sound. The actual quiet recorded simmer remains unchanged. Genuine Gomez burning barrel retains original fire; the checkpoint contact/revisit tune remains unchanged pending evidence of a separate complaint about that short cue.

The first forest emitter now sits 24.5 m west of the yard beyond its authored clearing, near the trees. Hut-only source settings: 4 m unity distance, 26 m max reach, -9 dB additional zone attenuation (bed -22 dB, detail -21 dB outside), -21 dB ceiling, original further -9 dB indoors. The exact other regional locations, gains, range, global weather, dialogue, other soundscape leases, user sliders and existing source assets are unchanged. This is an acoustic anchor only, no change to scenery or collision.

Native `tests/checkpoint_regional_mix_qa.gd`: actual release imports, actual StumpHome.FIRE position and actual Campfire.light_up, actual RegionalAmbience setup and lease, camera listener and AudioEffectCapture at 100% Ambience slider. Global weather muted only for this controlled comparison; this isolates the two physically overlapping sources, not the entire game mix. Companion harness `regional_ambience_native_qa.gd` covers all regional lifecycle/local/guest/menu/scene and cleanup. Run with actual game directory and Godot 4.8:

```sh
MIX_CAPTURE_DIR=/absolute/existing/dir godot --headless --rendering-method gl_compatibility --script tests/checkpoint_regional_mix_qa.gd
godot --headless --rendering-method gl_compatibility --script tests/regional_ambience_native_qa.gd
```

The full Android audio mix and physical OnePlus retest remain unverified.

Native capture results (linear PCM RMS / peak, 100% Ambience):

| Listener/isolated source | Released | Candidate |
|---|---:|---:|
| Kettle alone, 0.3 m | .004374 / .018339 | .004374 / .018339 |
| Forest at kettle, 0.3 m | .069860 / .309088 | .000036 / .000184 |
| Combined at kettle | .070106 / .301890 | .004364 / .018305 |
| Forest at kettle, opposite side | .069942 / .309088 | .000036 / .000184 |
| Forest at game camera offset, +2 m vertical / +4 m horizontal | .031641 / .134895 | .000028 / .000144 |
| Forest at its own source, 0.3 m | .071604 / .316436 | .004327 / .017623 |

Combined kettle-yard RMS decreases by about 24 dB; the new isolated forest is about as quiet as the kettle when standing alongside its own tree source. The mix fixture passes 9/9; original stock-release confirmation passes 3/3. Regional lifecycle regression is 28/28 both released/candidate. Both regional lifecycle runs exhibit the identical existing teardown diagnostic (8 leaked ObjectDB instances/2 resources at process exit), despite its own producer and stream weak-reference cleanup checks passing. The focused mix processes have no such teardown warning. 
