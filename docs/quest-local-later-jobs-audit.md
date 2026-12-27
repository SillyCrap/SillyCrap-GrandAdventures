# Later ordinary jobs: localization audit (Dec 27)

Scope: Walter, Casey, Ralph, Belton, Moo Shu, Pip and original local-area
contract in [quest-local-area-runtime.md](quest-local-area-runtime.md).
No new quests, altered actors, world meshes, imports, game clock or release.

Two genuine defects were reproduced in original Godot terrain, street and
tavern fixtures. Pip's single cache keyed the last viewer, so normal local
and remote private offer updates invalidated one another. The unchanged
real rope and 60 alternating dual-seat local iterations incurred 480 native
support surveys, 18,616 microseconds total; both seats saw a valid offer
all 60 iterations. The per-seat, actual body-size/mask/rope keyed 0.8s cache
retake observed 40 surveys, 3,081 microseconds, both offers still visible
60/60. Authenticated ENet guest plus local host retake observed 42 surveys, 2,492 microseconds.
This is a scoped physical-query count/time, not a whole-game FPS claim.

A cold offer survey while player and quest giver were 100m above the pickup
location performed one unoccupied native survey for Casey and one for Ralph.
Ralph additionally advertised an impossible pickup on the other elevation.
Both now reject before ray work based on real 3D pickup/viewer/giver proximity.
An invalid survey at a genuinely nearby accepted pickup now retries at most
twice a second instead of on each frame; departure resets the retry. The
original deck/ground ray and shape checks are unchanged, and failed survey
results are cached per existing authored candidate rather than by viewer.

Accepted Casey/Ralph test uses actual local and authenticated ENet B input,
real original models and authored physical collision. After paying nothing
to accept, owner moves 100m vertically above the pickup: native physical
surveys stop, static prop and private guest visual clear, accepted timer
and journal continue. Save/restore preserves claim and does not mount
distant art. Returning remounts the same objective; a real temporary solid
blocker demonstrates bounded failed support attempts. Removal permits
pickup, cargo travels with the actual owner across checkpoint relocation,
and return grants exactly normal gold, not the other seat's wallet.
Both far viewers and mixed vertical/horizontal far positions show zero
physical support scans during 60 native updates.

Walter, Belton, Moo Shu and Pip accepted progression uses actual 3D
contact before any ray/shape, owner eligibility and phase. No added polling,
clock pauses or deferred save writes. The other original ordinary quests
retain their established local presentation and accepted ledger behavior;
no common quest dispatcher or save/network code was changed.

Run `GODOT_BIN=godot tests/quest_local_later_jobs_qa.sh`. Native headless
local 30/30, two-process ENet host 36/36 and guest 8/8 passed, in addition to the separate 8/8 local and 9/9 host audit assertions. All six prior local quest regressions passed 85/85. This is an
isolated authored terrain fixture with explicit checkpoint-like relocations
and actual input, not a full rendered physical-device or all-route test.

Supplemental actual native B acceptance and departure checks: Walter4/4, Belton5/5, Moo Shu7/7, Pip9/9. Horizontal relocation and same-XZ +100m departure prevent scoring; timers advance, existing native flight or patrol motion continues, active cue and partial escort clear. Run the four `tests/audit_*_departure.gd` scripts with normal headless native project and disposable XDG data, separate from ENet fixtures.
