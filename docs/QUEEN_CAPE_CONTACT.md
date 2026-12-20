# Queen Bee’s cape contact

The cape remains separately skinned with three fixed collar points and six
movable cloth points. The visual solver projects a small set of fabric
samples out of an approximate back surface **after** the cloth substeps. The
surface is baked from the actual rebuilt torso in flight, resting, and seated
shapes. Only depth and inward velocity are corrected; the hem can still sway,
settle and react to motion. There is no new gameplay collider, or any rigid
attachment below the collar.

The body-contact bake is model-specific. If the Queen’s body, cape skin
weights, or morphs change materially, regenerate the solver with
`tools/rig/bake_queen_cape_contacts.py` and recheck flight, strong turns,
seated posture, and the collar. Use the pre-contact cloth solver as the
template (commit `47053c5` holds the last version before this contact pass).
`tests/queen_honey_motion_qa.gd` checks pinned collar points, free hem travel,
and convergence around the new seated shape. `tests/queen_honey_live_qa.gd`
checks the actual Main-scene Queen and the unchanged encounter behavior.

The native pose comparison samples free cape triangle interiors against the
actual torso in five flight and seating cases. The intentional fixed collar
overlap is excluded. This is visual/geometry coverage, not a device frame-time
benchmark.

```sh
git show 47053c5:scripts/queen_cape_cloth.gd > /tmp/queen-cape-before.gd
godot --headless --path . --script tests/queen_cape_contact_trace.gd -- \\
  "$PWD/assets/models/folk/queenbee.glb" /tmp/queen-cape-before.gd \\
  "$PWD/scripts/queen_cape_cloth.gd" /tmp/queen-cape-trace.json
python tools/rig/score_queen_cape_clearance.py \\
  assets/models/folk/queenbee.glb /tmp/queen-cape-trace.json
```

The Python scorer uses NumPy. It asserts five mode coverage and no sampled
mobile fabric penetration deeper than 15 mm in the source model.
