# Niu Hu motion admission and capture-sequence review (not campaign)

Independent source-only preparation following the native mirror-site/local transition review. **No real campaign activation, combat damage, capture ownership, Jui or Tarot reward, checkpoint, network API, active UI hook, asset edit or gameplay balance is introduced.** The original 36-control native Niu Hu locomotion asset is unchanged. The actual local mirror's public activation remains disabled.

`niu_capture_motion_contract.gd` inspects the real native imported model and actual AnimationPlayer/Skeleton3D. The current native GLTF has:
- idle breathing, 2.041667 seconds, 7 changing real skeleton bones;
- grounded ready transition, 2.041667 seconds, 20 changing bones;
- contact walk preview, 2.041667 seconds, 20 changing bones;
- Raised Paw Preview (explicitly NOT an authored attack).

Missing genuine roles: attack, recoil, yielded holding motion and device stabilization motion. Existing native clip names must resolve uniquely, with finite duration and real varying position/rotation tracks targeting the actual native skeleton; no fabricated names, reused clip aliases, unrelated source model, nor combat role labelled preview. Explicit trusted authoring data must specify ordered native animation time markers:

| Role | Expected marker sequence (actual seconds supplied by artist) |
| --- | --- |
| attack | telegraph → commit → contact_on → contact_off → recover |
| recoil | recoil_peak → settle |
| yield | yield_begin → yield_hold |
| stabilize | device_contact → seal_complete |

No exact animation times are invented. Manifest inspection establishes source coverage only, not mesh strain, planted contact, visible motion, correct contact window or actual collision. The current authentic asset fails admission. When new native clips exist, actual per-pose deformation and support, authored contact volumes, visible silhouette, native attack sweep and arena/roster compatibility must be independently checked; see the separate Astra motion handoff.

`niu_capture_battle_sequence.gd` is an **offline detached review state machine**, no persistence. Native review admission calls the actual source audit and delegates owner/realm authority to the future private local actor. The state permits one outgoing physical contact during the authored window; repeated or stale marker generation and repeated player ram epoch are rejected. A verified player-contact receipt can interrupt attacks and begins recoil/yield. An explicit configurable review contact goal is supplied by the future actor (there is no canonical health or damage count here). Yield motion reaches hold before deliberate personal-device use can begin stabilization; physical presence/device must remain verified during the subsequent authored markers. Loss of proximity cancels the receipt sequence; cancellation or lost lease cannot progress. The end state is **FINISHED_REVIEW**, never an award. Test uses explicit detached sequence fixture only after verifying native admission fails. The boolean evidence arguments are deliberately private future *host physical adapter* inputs, not remotely callable data or proof by themselves. The native adapter must derive player attack epoch/deliberate ram, facing and actual collision sweep/LOS; similarly creature damage, stabilization and persisted ownership require real native actor/seat/realm proof. A real campaign roster balance and capture outcome are not yet established.

Verification on actual Godot 4.8, isolated current source snapshot: native motion gate **9/9** (actual source loaded and classified missing combat motions; preview/reuse/invented clip and unrelated model refused); state-machine fixture **28/28** (actual source admission refuses, detached ordered contact/recoil/yield/device review and authority/cancellation checks pass). Both exit0, with engine shutdown 8 ObjectDB and 2 resource-in-use warnings; no false clean-shutdown claim. Logs retained under asset-audits. No real battle/capture, visible in-game render, hardware, LAN, stream or Main integration test was attempted in this stage.

Run from a disposable project/test profile:
```
godot --headless --path . --script res://tests/niu_capture_motion_contract_qa.gd
godot --headless --path . --script res://tests/niu_capture_battle_sequence_qa.gd
```
