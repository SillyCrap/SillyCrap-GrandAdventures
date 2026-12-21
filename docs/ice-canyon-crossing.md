# Ice Canyon crossing

The walk-in route runs from the Lantern Town shelf on the south to the
chasm ledge on the north. The blue ice is still a real gate. A shove
cracks it, and either the existing repeated shove or Stiffles's head-butt
opens it. The opening and ice collision are not moved.

Two solid props had occupied the main through-line. The checkpoint bowl
now sits on the east shoulder on the approach; its trigger still catches
players walking down the middle. The optional honey jar sits on the
opposite shoulder after the gate. Neither is now an accidental second
gate. The old checkpoint position is an alias for the new surveyed
five-player pads. The jar keeps its original collection ID and positional
save key.

`tests/ice_canyon_crossing_qa.gd` exercises the actual Main scene in
Godot Compatibility. It covers the approach, both walks after the gate
opens, the checkpoint and the old respawn position. Desktop movement
checks are distinct from scoped rendered views; handheld performance and
the full visual grade are not verified by this pass.
