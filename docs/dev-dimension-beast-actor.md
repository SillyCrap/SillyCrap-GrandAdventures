# Development only – source capture-beast practice actor

These are the five owner-provided dimension **capture beasts**, distinct from Medusa's Tarot bosses. This is an explicitly temporary local developer practice/test actor; neither a campaign encounter nor an implemented campaign capture, reward, bestiary or inventory system.

## Actual source model catalog

| Stable identifier | Owner source | Native fitted derivative | Existing clip roles |
|---|---|---|---|
| niu_hu_crushing_chasm | Niu Hu the Crushing Chasm | locomotion/niu_hu_crushing_chasm_locomotion.gltf | idle breathing, raised paw, grounded ready, contact walk |
| phantom_blizzard_fox | Phantom Blizzard Fox | rig/phantom_blizzard_fox_rig.gltf | idle plume drift, tail fan |
| thunderhorn_bellwraith | Thunderhorn Bellwraith | rig/thunderhorn_bellwraith_rig.gltf | idle vigil, listening |
| tusker_boar_demon_fengxi | Tusker Boar Demon Fengxi | rig/tusker_boar_demon_fengxi_rig.gltf | idle snort, stance shift |
| shadow_wing_crane_xianhe | Shadow-Wing Crane Xianhe | rig/shadow_wing_crane_xianhe_motion.gltf | idle watchful breath, wing/feather preview, neck scan, suspended wingbeat |

All appear under the corresponding `res://assets/models/dimension_capture/beasts/<id>/` folder. The actor consumes the real imported source rigs/textures; it does not generate substitute animals, bodies, animation or canon attacks. It computes a neutral foot-anchor from the actual source AABB. Its compact torso collision is a practice body, not a wing/tail hitbox. Locomotion and wingbeat are **native motion previews** only; this actor does not move around a world or award campaign combat damage.

## Reusable interface

`scripts/dev_dimension_beast_actor.gd` exposes:

- `catalog()`, `source_for(id)`: exact native source path and clip map, each catalog record explicitly `preview_only`.
- `setup(main, pet, id, health=3)`: creates authentic model, real AnimationPlayer, fitted Skeleton3D, compact physical body, private test health, and clearly marked dev label.
- `arm()`: starts the native idle. Setup/arm may occur just before arena enters the tree; attacks require in-tree actual live local Main authority.
- `play_preview(role)`: exact source role, using actor-private animation library copies. Idle loops and previews are one-shot, automatically returning to native idle. No changes to imported source resources.
- `accept_player_ram(source, facing, force, epoch)`: actual Pet's deliberate slide/swept bottle entry. Validates exact authorized local Pet and seat wallet ownership, PLAYING/offline status, nonremote/nonleaving/nonpuppet/noncompanion controls, active gesture type and exact fresh epoch, finite force, source direction and physical range, unobstructed line of sight. A generic `get_hit` call intentionally cannot bypass this.
- `demo_capture(source)`: single-use dev demonstration after private test health reaches zero; only the same nearby owner, valid even through their pause menu. Hides the temporary actor and marks capture complete. No creature awarded, no talisman procedure asserted, no campaign mutation.
- `snapshot()`; signals `hit_accepted(remaining,maximum)`, `dev_capture_ready`, `dev_captured`.

At this stage there is no authored canonical damage or capture sequence for these creatures. A player takes no campaign damage, no campaign checkpoint is set, and no inventory or rewards are changed by this actor. The dev arena/codes and safe return are separate integration responsibilities.

## Verification (native Godot 4.8)
The private source actor test fixture loads the actual Pet class and Game autoload and exact committed source model paths; the test Main wraps local seat state without instantiating the whole mountain. `godot --headless --path . --script tests/dev_dimension_beast_actor_qa.gd`: **126/126** checks passed.

- Every real weighted source, fitted native skeleton, authentic clip name, all 14 clip roles moving actual native skeleton joints, private looping idle and one-shot action return proven.
- Actual Godot PhysicsBody3D movement/contacts between the real Pet and each of the five actor collider bodies, followed by actual `Pet._hit_folk` dispatch. Three distinct deliberate gestures exhaust the test health; repeated/passive, non-owner, mismatched/remote/leaving/uncontrolled, wrong direction/nonfinite force, foreign epoch, inactive/paused, online/title, distant or wall-blocked requests rejected.
- Wrong seat and distant capture rejected; single-use own menu demonstration accepted only at zero health. Five actual Game wallets, Tarot ownership and checkpoints unchanged before/after.
- Native skinned geometry was sampled from actual Godot rig transforms and source material UVs in idle/action (front/three-quarter/side CPU visual inspection); actual sampled ground minima ranged from approximately −6mm to +2mm relative to test floor. No full campaign/physical device or graphics-rendered whole-world encounter claim. The source snapshots are diagnostic, not a polished game capture.

No release created.
