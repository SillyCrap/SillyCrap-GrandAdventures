# Hall of Mirrors — playable isolated prototype

Source concept: owner-supplied Hall of Mirrors reference (Library image
SHA256 781b9178e1c187fd88c73c1f60cfb57f52b9d4eb577eff4c3342ded7c4b43c2d).
This is an interior scene, not an approved surface location or a recipe mapping.

## The actual puzzle

- Four physical rotating mirror plates with original bronze/polished-glass
  ornament, reflected gold and violet beams, and two receiver seals.
- Players deliberately interact using B near each mirror from a supported floor.
  No automatic rotations, waypoint arrows or hints.
- Two independent physical raycast chains must each hit their respective
  receiver after at least two reflections. Ordinary solid scene geometry blocks
  rays as well. Actual visible beams follow the computed hit points and normals.
- Both seals must light before the solid portcullis rises. Walk through its
  real collision opening and interact with the original modeled optical tool.
- The emitted preview receipt is not gold, a power-up, or a Doc recipe grant.
  Production quest/recipe mapping is explicitly deferred pending owner assignment.
- The controller must authenticate the visit owner, consume a fresh native
  interaction edge, apply safe portal travel, and keep the return available even
  before puzzle completion. The chamber accepts only one active visitor at a
  time; next authenticated entrant gets reset optics. A fall candidate is
  available to the controller only for the current owner below the chamber;
  the controller checks landing and avoids checkpoint mutation.

## Authored geometry and source fidelity

Scene path: `res://dungeons/hall_of_mirrors.tscn`.
Contained script creates a genuine traversable cavern, fractured vault shell,
actual stone platforms, functional bridge rail collision, dark bronze mirrors,
magical lit ravine, curved-roof temple gates, lanterns, chains, visual talismans,
four original non-roster guardian sculptures, bronze portcullis and a modeled
optical tool. No concept-image plane or floating placeholder asset is used.

Authentic existing dependencies: `assets/models/kit/dock_gate.glb`,
`cliff_gate.glb`, `boulders.glb`, and
`assets/textures/painted/rock.png` / `rock_n.png`.
The isolated fixture used the exact recovered current-runtime donor files.
Their byte hashes are recorded with the stage manifest, not duplicated in the
stage. Art direction remains a first pass: the reference has more complex
intricately carved dragons, substantially richer statue sculpting and temple
facades, fractured terrain and layered gold/violet volumetric particles.
The scene is not a final fidelity or optimization claim. Production game
camera/world streaming, visual material equivalence across rendering backends,
mobile/Steam Deck resources, and actual playable-rig clearance remain pending.

## Native test

Godot 4.8, actual isolated production scene, actual physics-based fixture actor
movement and fresh Input action B, no teleport in the solved route. Native
46/46 assertions pass; continuous 83.525m walk from actual EntryMarker to
the four mirrors, through the physically opened portcullis, tool pickup, and
back to original exit. Tests include physical locked-door obstruction, valid
and wrong-owner interaction, each reflection chain independently, exact one
receipt, doorway clearance, seat reset, and recovery-candidate checks.
Explicit injected fall happens only after completed walk.

The test does not instantiate the game's unavailable full Main/Pet scene or
claim a released Android/Windows/Linux build. The separate portal-controller
integration harness tests local/remote authenticated entry and return.
Run from full compatible checkout:
```sh
godot --headless --path . --script res://tests/hall_of_mirrors_native_qa.gd --fixed-fps 60
```
The offline review tool exports the actual native geometry through GLTFDocument
and reimports it into Blender; changes are limited to review camera/lighting,
atmosphere and ravine shader representation. This is not a Godot runtime frame
or gameplay recording. 

A separate native exhaustive test enumerated all 256 discrete mirror-angle
combinations using the actual collider and tracing implementation. Exactly
one configuration lit both receivers: [3, 1, 1, 1]. This complements the
continuous physical Input-based solution (and is not itself movement QA).

## Subsequent verified art revision

The current source includes the stronger [art pass](HALL_OF_MIRRORS_ART_PASS.md), reusing exact Claude cave/rock, hand-authored mirror relief, stone/wood/architecture assets. 48/48 interior (all 256 optics states), exact 90 collision shape hashes unchanged and fresh standalone framed review 81/81. See [native site survey](HALL_OF_MIRRORS_SITE_SURVEY_DEC27.md) and [windy shadow clue](HIDDEN_DUNGEON_SMOKE_TRAIL.md). Main campaign activation and actual game hardware remain pending.
