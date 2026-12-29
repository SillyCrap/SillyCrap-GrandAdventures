# Stiffles & Larry Pinball

An original, local arcade playfield for Boots & Pants. No purchased commercial table layout, music, game ROM, campaign rewards, or player progression access. Builds on the Pet World cabinet interface, with a separate field script.

- 960×540 table with a dedicated launcher lane, curved roof, five scoring bumpers, three upper targets, two independent physically moving flippers, central drain, three balls and a session high score.
- Scenic playfield illustration: a snowy mountain climb with bridges, lantern-lit temple roofs and pines, an original miniature corrupted boxing Bear champion at Bear’s Peak, and full-body cutouts assembled from each character’s six original layered SillyPad body pieces. Drawn behind the unchanged physical table rails; no new texture or model dependencies.
- Stiffles' ringing bell and Larry's fart bumper use the existing game-owned SillyPad puppet artwork and sound clips; the target and two lower bumper effects also use those clips. Only one quiet sound voice, with a cooldown to avoid a noisy pile-up. No music.
- Controller: Left or Jump holds the left flipper; Right or Action holds the right; Up or Interact launches; Down or Signature nudges; Swap recenters tilt (or resets after game over). Start/Leave exit. Touch and mouse have visible LEFT / RIGHT / LAUNCH / NUDGE / RESET / EXIT controls. Two touch fingers work independently.
- Optional motion nudge is deliberate-change triggered, capped and has a 1.8-second cooldown. Regular play works fully without a sensor. Attract preview is silent and static when active is false.
- Fixed 240Hz bounded simulation with continuous velocity, moving flipper segments, collision response and bumper contact cooldown. The ball is not teleported to score, and it physically drains. High score is session-local, not shared/persisted.

## Verification

Isolated native Godot 4.8 test using user-owned original art/audio and the exact field:
`godot --headless --path <project> --script res://tests/stiffles_pinball_field_qa.gd`

30/30 checks passed. The deterministic full-session controller-only test does not inject a ball position or velocity: 18,400 points, 17 actual active-flipper impacts, 63 bumper contacts, 3 actual drains and game over. Additional native tests exercise both independent touch flippers, mouse launch, contact debounce, launcher path, one-voice dispatch, cooldown, reset/high score and silent attract. This is a scoped field verification, not a full campaign or physical Android/controller device test.
