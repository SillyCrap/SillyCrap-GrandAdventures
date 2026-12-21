# Frostbite courtyard bell

The original lacquered pavilion and court now carry a hollow, cast-bronze
bell with a flared lip, patina, decorative bands, a visible clapper and
a rope handle. The small gust-driven baseline is silent. A contact with
the handle gives the bell a directional kick, with the clapper lagging
behind as it settles. B / Interact still rings the bell.

The handle sensor is non-solid and only accepts actual local controlled
pet movement toward the handle or an active attack nearby. Brushing past
the outside of the pavilion does not ring it; moving against the rope
does. The original solid shell volume, walkway and roofing remain in
place. Ringing uses one positional SFX voice with a shared cooldown, so
two nearby players cannot layer repeated rings.

The raised bronze and rim have a softer polish than the oxidized patches.
One [Godot ReflectionProbe](https://docs.godotengine.org/en/stable/classes/class_reflectionprobe.html)
captures only the nearby timber pavilion and court, not the bell itself
or moving players. The probe affects only the bronze shell, updates once,
and uses no shadow pass or screen-space reflections.

- `tests/frostbite_court_bell_qa.gd`: starts the real game with two seats;
  verifies Interact, movement and attack contact, quiet wind sway,
  ringing cooldown, settling, and the original collider dimensions.
- `tests/frostbite_finish_views.gd -- /absolute/output bell`: captures
  the real courtyard builder on a cropped native Godot terrain view, with a matched probe off/on comparison.
