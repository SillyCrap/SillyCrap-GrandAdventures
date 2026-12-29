# Boots & Pants Club — two separate local arcades

The existing SillyPad Pet World remains at club-relative (31, 0, -1.95).
The separately playable Stiffles & Larry pinball cabinet is at (28.8, 0,
-1.95), facing +Z in the original lower CoatCheckMaze partition. Both
have independently grounded convex collision shells, original project
timber/normal texture, brushed brass trim, live unshaded screen and
physical button meshes. Pinball has a distinct blue/gold marquee and
two brass-rimmed flipper buttons plus a launch plunger instead of the
Pet World joystick. Existing roof, doors, public aisles, stage, music,
other gameplay and geometry are unchanged.

The club-owned ClubArcadeCoordinator aggregates seat input ownership
through Main's already-shipped pet_arcade gate. No Main, network, save,
inventory, economy, rewards, or checkpoint hooks are changed. Each
cabinet keeps its own session dictionary, independent private field
SubViewport, per-seat exit release guards and proximity-limited one-frame
silent attract still. An already-playing seat cannot open another cabinet;
two separate local seats can play simultaneously, without displacing the
first modal, and can leave/switch independently. A cabinet unload removes
its own session and gate, and the coordinator clears its Main reference
when the club unloads. Pet World retains its original runtime-local
affection and all original articulated puppet controls.

Pinball is free play: Left/Jump and Right/Action control the two real
flippers; Up/Interact launches; Signature/Down nudges; Swap recalibrates
optional motion sensors (or resets at game over); Start/Leave exits.
Touch/mouse operate the visible buttons. The shared panel uses the same
actual seat viewport, logical 960×540 letterbox mapping and supported
Android/iOS or motion-controller sensor APIs. A controller with no sensor
still uses the normal digital input. The pinball game is entirely local
visual simulation, with its own score/balls, not campaign currency. No new
music. Actual pinball physics/art/provenance and detailed independent field
QA are documented by its companion field implementation.

The owner expressly deferred the proposed ghost maze; no such cabinet,
path, placeholder, field or source has been included.

## Validation scope

Use normal native Godot 4.8 with the complete project:
```sh
godot --headless --path . --audio-driver Dummy -s tests/club_arcade_pair_scope_qa.gd
godot --headless --path . --audio-driver Dummy -s tests/club_arcade_pair_main_qa.gd
```

The first test uses the actual mountain, real club construction, real
collision rays and native Stiffles/Larry control bodies to prove both
cabinet approaches and original aisle return. The second uses actual
Main, both original controlled seats, both actual game fields, mapped
inputs, and verifies independent active textures, menu isolation, safe
exit/teardown/cutscene and no economy/checkpoint mutation. The original
compact Pet World native field regression is preserved.

These results do not establish hardware sensor behavior on Android,
Windows or Deck, or a new full ENet multi-device session. Guest-controlled
clients retain the existing local-only sandbox and neutral campaign input
behavior, not independent transported game scores. Native rendered
screenshots could not be captured in this environment after standard
graphics display initialization failed. No pixel preview is asserted.

### Actual native capture when a graphics-capable display is available

```sh
mkdir -p /tmp/club-arcade-shots
godot --path . --audio-driver Dummy --rendering-method gl_compatibility \
  --resolution 1280x720 -s tests/club_arcade_pair_capture.gd -- /tmp/club-arcade-shots
```

The script constructs actual source club and original sampled mountain
terrain, uses the native camera, captures both physical cabinets and
their playable attract displays together, separate cabinet angles and
original aisle context, then captures each actual live field directly
from its native 960×540 SubViewport after dropping a treat/flinging a ball
or launching the pinball. Expected filenames:
`both-arcades-in-club.png`, `pet-world-cabinet.png`,
`pinball-cabinet.png`, `arcade-aisle-context.png`,
`pet-world-active.png`, `pinball-active.png`.
A headless run explicitly refuses to create images; script parse-only
native validation passed. No generated/mock screenshot substitutes.

### Actual integration results

- Original compact Pet World regression: 22/22, exit 0, no script errors.
- Native physical region: both cabinet front rays hit their own solid;
  each original Stiffles and Larry body traversed the public aisle,
  approached both cabinets and returned without a jump or collision block;
  exit 0, no errors.
- Actual Main pair: 22/22, exit 0, no warnings/errors. Actual mapped
  Interact starts each independent session, actual mapped pinball launch
  moves its ball, both flippers respond to the second seat simultaneously,
  the original Pet World remains independent; Start releases only the
  first owner and that physical player walks away while the second keeps
  playing. Main's cutscene-state guard safely closes the other session;
  the second seat then switches cabinet and isolated cabinet teardown
  releases its gate. Neither seat's wallet nor kettle checkpoint changed.
  This integration run used pinball field blob
  `caa7234f9d214b2df5d82f9feafb6ab04b069f32`; any subsequent art-only
  revision should receive its own exact native field QA.
- Native screenshot script parse-only: exit 0. No display output claimed.
