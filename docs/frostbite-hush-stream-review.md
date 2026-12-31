# Frostbite Brother Hush: visual lease regression review

**Finding (December 30, 2026): obsolete eager-visual test expectation, not a demonstrated missing monk or world defect.**

The current Folk enrollment still creates exactly the named Brother Hush from
the principal hall's `ShelfHouse/QuietHallCenter`, with the original
`goat` asset (`res://assets/models/stiffles.glb`), three authored household
stops and `collision_layer=0`. NPC setup deliberately streams production
Main character visuals: before a nearby player arrives, the actor object and
routine exist, but `anim` is null. `visual_stream.gd` pins real actors
within 32 m of a player and loads their authenticated visual asset. Therefore
the old Main QA's unconditional `quiet.anim != null` assertion at the
initial remote starting position was invalid after the residency change.

## Fixture correction
- At the original early assertion, check persistent Folk membership, exact
  identity and authentic asset availability, nonblocking collision, three
  authored routines, and home inside the hall.
- At the courtyard, wait up to 18 seconds of wall time for the **normal**
  native visual lease and floor contact, then require the imported skeleton,
  actual idle/sit animations, same ObjectID and original nonblocking status.
  Retain both original full routes and all later quest/bell/checkpoint checks.
- The `--hush-only` option stages one actual hero at the original public
  courtyard once, then physically walks the original ten-point staircase,
  doorway, interior and return route. No forced visual mount or actor teleport.

## Evidence
The separate scoped native fixture uses the original ClimbTowns monastery
builder and real height map/colliders, the exact Brother Hush actor definition
and routine, actual `MountainLocals.Resident` and `visual_stream.gd`, and
a real Stiffles Pet. The reduced host supplies ordinary player interest; the
fixture explicitly enables production visual streaming because it does not
assemble the full Main. No visual is forced or fabricated.

Godot 4.8 stable, headless:
- Initial persistent Hush actor: no model and no AnimationPlayer before
  player interest; exact authentic asset declared.
- Approaching Pet caused actual streamed model acquisition, 31-bone imported
  native rig, real `sit` animation, same ObjectID, grounded, nonblocking.
- Stiffles reached all ten original court/stair/door/hall/return waypoints by
  real physics movement. Hush stayed grounded in the authored room at
  hall-local (-1.849976, .000015, .380005).
- Process exit **0**, no script errors. Full output:
  [scope log](qa/frostbite_hush_stream_scope.log).

The independent production Main `--hush-only` run timed out at 180 seconds
(exit 124) during startup, before fixture checkpoints or assertions; the
full mountain route and device behavior are therefore not re-certified.
No runtime scripts, character assets, world geometry, positions, paths or
quest behavior were altered. The separate Bear gym/minecart hold is untouched.

Run from the imported project:
```sh
godot --headless --path . --fixed-fps 60 --script tests/frostbite_hush_stream_scope_qa.gd
godot --headless --path . --fixed-fps 60 --script tests/frostbite_reopened_main_qa.gd -- --hush-only
```
The second command requires normal full Main startup; only the first passed
in this review.
