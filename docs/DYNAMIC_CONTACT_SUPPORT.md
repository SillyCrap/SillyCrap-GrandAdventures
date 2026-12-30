# Dynamic contact support · Casey moving surfaces

Owner request: adaptive hands/feet and move transitions on changes in input and terrain. This is a scoped extension of Astra's authored Casey footing, not a replacement of the roster animations.

* Physics admits a moving support only if the controlled character actually has a floor-like native slide collision with the exact AnimatableBody3D. An unrelated cart, rigid prop, or airborne actor is not a support.
* Each hoof holds a weak, ObjectID-checked point and normal in the support's local coordinates. The skeleton modifier reads a live transformed plane, using the inverse transpose for normals. No physics-space query or gameplay root movement occurs in the modifier.
* Lost, deleted, abruptly teleported/rotated, invalid, or too-steep supports fail closed. Stationary terrain, existing step and wall checks, and authored reach/stride bounds remain.
* The narrow Casey-only controller hook now permits ordinary foothold sampling while grounded on a ride surface, but returns before deep chin-skid activation. Existing specials, KO, jump, land, chew and ragdoll gates remain. Casey's overdrive itself remains unchanged. No other character controller logic is touched.
* The generic contact lease can later support hand/paw contact when an authenticated, character-specific contact solver is ready. Hand placement and the rest of the roster are NOT completed here.

## Scoped evidence

Actual source `casey_overdrive.glb` (Git blob dea27a20b89ccf7dd5baca7413422d32b487760a), original 78-bone skeleton, original walk/idle clips and actual CaseyOverdrive modifier callback. At 30, 60 and 120 fixed FPS, a minimal Godot 4.8 source fixture passed 21/21 checks each (63 total). The authentic actor obtained all four leases on 90/90 physics samples while the native deck translated and tilted. 89/90 sampled poses changed the actual front hoof; maximum smoothed slope correction 0.01139m at unit scale. 90/90 visual pose calls left body transform and velocity unchanged. Wrong moving collider, airborne, abrupt pose, and freed-object rejection and existing skid cancellation passed. This fixture uses a real GLB, CharacterBody3D and AnimatableBody3D, but is not a full Pet/world, physical platform/build or LAN/split-screen playtest.

Run the native fixture after import: `godot --headless --path . --fixed-fps 60 -s tests/dynamic_contact_support_qa.gd`. The branch for other roster motion remains Astra/Codex-owned. Integrate pending changes against current main without overriding the narrow Casey hook. 

## Actual automatic modifier lifecycle (December 30)

A second independent A/B fixture uses Godot's automatic `SkeletonModifier3D.modification_processed` lifecycle instead of manually applying a modifier repeatedly (the latter cannot establish the underlying pose restoration). Two matching native CharacterBody3D actors use the same authentic Casey model, idle clip and identical tilting/translating AnimatableBody3D decks. Only the adaptive contact is enabled on one. The rendered 6-second comparison was sent to the owner; integrated over the visual test's 566 matched modifier callbacks per side, summed absolute hoof-rim clearance error was 60.31675 vs 7.37828 (87.8% lower). This is an isolated Godot test scene, not a live world/cart playtest.

The durable headless regression `tests/dynamic_contact_modifier_qa.gd` further excludes warm-up from its measurements: 6/6 at each of 30/60/120 fixed FPS (18 total); matched automatic modifier callbacks 539/719/1079 on each side respectively. Mean summed four-rim error at 60 FPS 0.106749 vs 0.008795m (91.76% lower), with comparable results at 30/120. Maximum difference of the two otherwise-identical physics body Y positions 0.001052m; zero velocity difference. Runtime reaches all four authenticated support leases over the moving deck. This independently validates real automatic modifier application/restoration, not all gameplay transitions or platform/device configurations. Run `godot --headless --path . --fixed-fps 60 -s tests/dynamic_contact_modifier_qa.gd` after importing the actual model.
