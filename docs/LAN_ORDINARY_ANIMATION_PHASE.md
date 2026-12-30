# Resident LAN ordinary animation phase and cadence

The owner's dynamic-motion direction includes changing movement during animations without bending limbs incorrectly or changing the intended input. The already enrolled original per-character contact adapters and the actual authored animations remain untouched.

## Scope

The existing ordinary LAN player snapshot had position, yaw, animation clip name and visibility, but its guest puppet always played a new clip with a fixed .15 s blend and used its local default playback speed. This could restart a stride at the walk/run threshold and decouple a guest's visible hoof/paw cadence from the host's actual movement.

This candidate records the exact already-selected host blend and phase-carry decision at Pet's original native animation transition. It samples only admitted, visible, ordinary ground motion using actual linear-loop AnimationPlayer clips named `idle`, `walk`, and `run`. It captures normalized phase, effective native rate and same-source transition serial without changing any controller logic. A separate presentation lease on the puppet uses the original host blend, seeds a new or rebased actor once, preserves its visible stride phase on a host-authorized walk/run phase-carry transition, and converges ordinary phase error gently through a capped playback-rate adjustment on the shortest cyclic path. It never seeks each snapshot or writes physics, skeleton bones, input or contacts. The original nonordinary clip path remains unchanged, including charge/scoot, jumps, ragdoll, power, character-specific special/held poses, cutscenes and procedural Super Slug. Idle/walk/run clips which are missing, nonlooping or ping-pong fail closed.

## Wire and isolation

Optional actor row index 16: `[clip, phase, rate, blend, carry_stride, transition_serial, source_pet_object_id]`.

- Clip must be one of the exact actual ordinary native linear loops on both actors. Phase is finite [0,1), rate .25–4.5, blend 0–.25 s, carry bool, serial positive bounded signed 32-bit and source ObjectID a positive signed 64-bit Variant int. Same source transition serial never wraps. Actor replacement, hidden/missing row, private scope/visit change, position snap, death, invalid sample or connection cleanup cannot keep an old timing lease. Older serial never overwrites a current same-source sample. 
- Authority sends the additional field only after existing per-recipient dungeon privacy, and only to authenticated peers with the existing resident-only hello. No new client input or RPC. The ordinary local host still simulates every controller. Streamed presenters do not receive or consume this row; existing unsupported modes stay unsupported.
- Prediction is capped at .20 s; expiry after .35 s releases the rate lease, restoring its prior owner when still owned. Same-source packet recovery avoids replay or a per-snapshot seek. Temporary correction is at most 25% or .45 speed units around the measured source rate; original nonordinary animations regain their existing rate/behavior.
- No extra model assets, bone rows, world or protocol-token changes here. Integrate after the coordinated LAN protocol bump; row 17 is reserved separately for any later authenticated wet-shake visual cue only if validated.

## Reproduction / verification gate

Source candidate is **not verified until the following actual imported source tests run**. The first test exercises two independent production Pet rigs on native ground through actual mapped movement, and delivers source snapshots on the ordinary puppet path. It additionally tests one actual carry seek, repeated same-clip soft correction, dropped/stale rows, validation, interruption, same-name identity, private-scope and out-of-band snap rejection. The second uses real independent ENet processes with production NetCoop, actual imported Larry bodies, native support and ordinary mapped guest controls in an isolated floor board. It exercises host-authoritative walk/run/reversal/idle, bounded packet gap/recovery, real character-specific scoot, same-name actor replacement, and actual omitted cutscene row. Neither claims physical hardware, full-world traversal, all character-specific special replication or streamed-package support.

```
HERO=stiffles godot --headless --path . --fixed-fps 60 --script tests/lan_loop_motion_pet_qa.gd
HERO=larry godot --headless --path . --fixed-fps 60 --script tests/lan_loop_motion_pet_qa.gd
sh tests/lan_loop_motion_enet_qa.sh godot
```

## Verified combined resident protocol20 scope (Dec 30)
Exact narrow loop hunks integrated with published Weaver, water and Jinx runtime; explicit bool types avoid GDScript dynamic inference. Host visible authorized ordinary looping clip provides bounded source ID and real native cadence/phase/blend, guest preserves phase across gait transitions and releases authority during stale gap, hidden actor, special, death or cutscene. Water row17 separately carries source ID and validated serial/mode/age only for visible ordinary nonprivate resident actors, including fresh baseline and consumed serials; old/retired actor source and repeated/invalid events cannot replay, session reset clears old identity. No guest physics, water contact, streamed presenter or authored move timing changes.

Actual two independent imported Pet scenes: Stiffles43/43 and Larry43/43, clean exit0. Two actual independent resident ENet scoped native scenes: host22/22 and guest25/25 clean exit0, actual mapped walk/run/reverse/stop, Larry scoot retains its special, packet gap and recovery, actual same-name host actor replacement and cutscene suppression. The host water visual event in this network-only test is synthetic to verify real row transport and no duplicate burst; actual mapped water/honey/mist and all thirteen real rigs were independently verified in water_shake_native_qa. Test harness moved to native .tscn scenes so authentic project autoloads are active. No script errors in the final scope; no full-world, visual render, streamed support or physical-device claim. No packaged release.

Combined post-integration Jinx regression on the same protocol20 runtime also passed host23/23 and guest16/16, both exit0 and no SCRIPT ERROR. The headless imported anchor emitted existing UID-to-text-path fallback warnings; real weighted anchor, native towing and reconnect checks still passed. See qa_evidence/jinx_combined_proto20_39.log. This is actual scoped ENet with final water/gait/Jinx source together, not complete authored-map traversal or build/export verification.
