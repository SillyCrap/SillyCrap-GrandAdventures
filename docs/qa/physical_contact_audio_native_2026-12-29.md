# Physical prop audio: first contact pass

Based on spatial audio commit `e221d0090c107b910a96112723001297c688d7ad`; both existing source preimages rechecked on live main `eb7ad1029ad8b6f21e4469502db47fd8d700b76f`.
Uses the existing contact cue pool and CC0-derived recorded `contact_wood_metal_01` and `contact_rocks_01/02` assets.

- Ordinary swinging wooden doors now produce one quiet recorded wood/metal touch once their existing leaf/body overlap and actual closing velocity confirm a gentle push. Proximity, lingering contact and repeated frames do not trigger it. Separation rearms it; a short per-door cooldown bounds different actors' touches. Hard impact still uses the existing punch/thud. No collision response, physics or movement changed.
- Charged boulder fracture retains the existing boom, all 16 moving rigid fragments and original cleanup. Only three fragments have temporary one-shot contact listeners; each sounds only when Godot reports the fragment's actual first body collision. Monitoring then stops and the listener frees; if the fragment never impacts, normal fragment teardown frees it. Recorded rubble impacts are distinct from the fracture event. Native loose ground tread remains in the prior spatial pass.
- A dedicated metal-only sample is not wired to a generic interact event, bell strike or nonexistent metal-body collision. No fake cue or ambient proximity trigger.

Verification: native Godot 4.8 fixture ran exact edited swing door, Boulder, rubble audio, native Stir/Synth and production Sfx sources; real static floor, real rigid bodies, recorded OGGs. Decor's model-only mesh provider was substituted with a small primitive to keep this test isolated. 18/18 native assertions passed with no errors/warnings. Existing generic punch/boom call traces were checked; their original sound asset binaries were not included in this focused fixture. Full-world, Android, physical audio and LAN tests remain pending.
