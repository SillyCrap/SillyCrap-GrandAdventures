# Full playable death ragdoll — Dec 26

Owner request: "Can you apply 100% rag doll when you die".

## Runtime
- Real lethal fall, fall plane, trapped-pit recovery and third accepted
  ordinary enemy hit now start one death state. Manual pause-menu
  "Return to checkpoint" is still immediate; it is not a death. Ordinary
  knockdowns, crown stuns, checkpoint admission, Larry's solo penguin
  rescue and authored movement/animation kits remain distinct.
- Original imported skeletons are used for every playable hero, including
  the grown Super Slug's current 42-bone authored rig. At death the visible
  skeleton's anatomical parts lose animation control and are driven by
  actual lazily created world-space RigidBody3D/capsule bodies and constrained
  ConeTwistJoint3D joints. The world-space approach avoids scaled physical
  bones for the 0.85–1.75m character imports. Physics starts at the real
  posed bone locations, not a generic biped or rest-pose replacement.
- Head, spine/hips/chest/neck, each available articulated limb/foot/hoof/
  hand/toe, jaw/tongue/ears/tails, flippers/stalks and selected soft
  appendages use actual physics wherever the source supports that anatomy.
  Eyes/lids/brows, hats and rigid props remain attached to their anatomical
  parent; cosmetic facial/prop controllers do not independently detach.
  Imported geometry, UVs, skin weights and original clips are unchanged.
- Death lasts 1.45s with no steering, no additional attack damage or
  interactions, no duplicate death/respawn event. Body follows true hips
  or pelvis for that seat's camera. Corpse collision is cosmetic/world-only
  and cannot block another player's controller. During delayed streamed
  checkpoint admission, physical bodies are released while the final
  corpse pose stays visible. Then existing guarded checkpoint return
  restores animation, collision and that seat's actual camera.
- No body/joint is created during ordinary play or for dormant models.
  Host alone simulates death. Existing ordered player snapshots include
  only a serial + active flag; a tiny independent bounded pose packet
  contains 15 bytes per moving bone (largest observed 615 bytes).
  Guests interpolate source-joint poses, without creating physics bodies.
  Stale/different serials and duplicate packets cannot revive or restart
  the corpse after an authoritative checkpoint return. No new gameplay
  damage RPC or client-authoritative death.
- The old PetRig ordinary recovery tween is canceled on a real death or
  forced reset; old physics nodes are detached immediately before rescaling.
  Astra's original tongue/bell tuning is preserved. No other ordinary
  knockdown/fall policy or world data is changed.

## Validation
Actual native Godot 4.8 production Pet setup, original source rigged models,
native physical floor/joints, actual modifier output and checkpoint path.
Not a full rendered world/Windows/Android/Steam Deck hardware test.

| Hero | Death rigid bodies | Relative joints actually changed |
|---|---:|---:|
| Stiffles | 23 | 22 |
| Larry | 26 | 25 |
| Carl | 25 | 24 |
| Belton | 25 | 23 |
| Alf | 21 | 20 |
| Casey | 41 | 40 |
| Cheeks | 17 | 16 |
| Walter | 23 | 22 |
| Granny Ram | 21 | 20 |
| Ralph | 22 | 21 |
| Gomez | 26 | 25 |
| Chef Whiskers | 27 | 26 |
| Super Slug | 37 | 36 |

- 95/95 final native checks: 65 modifier samples per hero; all physical
  source joints track actual body positions to within 0.05mm, maximum
  constraint anchor error under the shove 6.3cm, no nonfinite poses or
  disconnected bodies, one real recovery and restored collider each,
  other seat untouched. Actual fatal 18m fall triggers death; ordinary
  knockdown stays ordinary; manual reset is immediate. Actual PetCamera
  checkpoint rebase verified. No script/physics errors in final log.
- 22/22 real two-process ENet checks: actual ordinary Pom-Eye medium roll
  does Larry remote seat's final hit, host original model goes limp,
  guest matching Larry skeleton receives moving source-joint poses while
  retaining zero physics bodies/joints, another hit is denied, only
  remote seat returns at checkpoint, stale corpse packet rejected.
- No rendered clip/visual inspection or device profiling in these native
  tests. Future human review should tune feel/shape limits for cartoon
  collapse; no changes to original art or physics outside death.
