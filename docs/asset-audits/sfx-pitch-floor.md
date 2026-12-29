# NPC impact audio pitch floor

Audited against exact current source at `afc58740e9f68f09f8b09502c5553967e00156b0` (Astra's previous runtime commit `770bfcaecb5c5831ee8cbfdeee9bb7900df9cee9`, then checklist only). At review time, current main returned the same two file blob hashes.

- `scripts/npc.gd` old Git object: `0ea997e985a4edba208e0ed9fbf84e08eac53436`. New: `5a92cb1e7cc508464b99390966b1c455fcec56be`.
- `scripts/sfx.gd` old Git object: `9143406251a7fb7b14c433d8c90e6996e40d8f7f`. New: `c3cdb37496981b7fa051c237441a69bbf9380280`.

Large NPC knockback force made punch pitch go to zero at force 4 and negative thereafter. Voice yelps could similarly underflow. Godot rejects a nonpositive pitch and leaves the pooled voice at its previous pitch (native reproduction attached). Clamp these three impact pitch calculations to 0.30 for audible low-pitch effects. The shared Sfx stream assignment also guarantees a positive finite value (minimum .05, neutral 1.0 for nonfinite); ordinary valid pitches at or above the respective floors remain identical. No hitboxes, timing, force, position, volume, bass or gameplay state changed.

## Repeatable native test

```sh
godot --headless -s tests/sfx_pitch_pool_qa.gd
```

It runs the actual Sfx script and native 32-player pool using a tiny silent AudioStreamWAV constructed in memory, no imported sound assets. The independent fixture used exact Sfx source and the same test driver. On the pre-fix source only, passing `-- baseline` reproduces two expected engine errors and stale pooled voice state (4/4 assertions). Candidate 65/65 with zero engine errors or warnings: ordinary pitch; negative, zero, nonfinite and near-zero inputs; force 4/5/10 punch/yelp pitch arithmetic; unchanged location and volume; wrapping the actual native pool twice with all final pitches verified.

Caller arithmetic is reproduced at the exact formula in the test. The full NPC hit/voice call path and device audio playback are not exercised by this isolated test. Logs attached as text; physical volume/pitch listening and integrated NPC encounter are still separate checks.

- Baseline log SHA256: `06132316e7282ec8dfb7a022db0722dc288e38c01cfb1b8a3e725de02bc80a4d`.
- Candidate log SHA256: `3c3c8e0e8303d5ddc220661ed1ed2d13d58bb2b8315fce344ce45cfc3310bb20`.
