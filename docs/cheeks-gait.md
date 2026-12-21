# Cheeks: grounded walk and quick step

**Scope:** playable Cheeks only. The camp leader and the ten original chicks
retain their existing animation libraries, routines and rally behavior. No
GLB, input, movement speed, jump, collider or route change.

## Reference and rig

The prior separate-toe mesh and left feather/leg weight repairs are the neutral
starting point. The native skeleton has individual thigh, shin and foot chains
on both sides; the hip's side shift is small and the real toes, not a skeletal
marker, are checked for contact. The original megaphone wing/arm tracks are
preserved. The exaggerated short leg lift is character stylization, not a
copy of measured chicken stride lengths.

- [Paxton et al., gait dynamics of broiler chickens](https://pubmed.ncbi.nlm.nih.gov/23685968/):
  use a little weight transfer across the feet, rather than making the entire
  model bounce off the floor.
- [Pratt, coordinated head and eye movement in walking chickens](https://pubmed.ncbi.nlm.nih.gov/7086341/):
  give Cheeks a subtle hold-and-catch-up head action, not a rigid head swing.

Two loops are baked offline from the current fit with
`godot --headless --path . --script res://tools/rig/bake_cheeks_gaits.gd`.
Steady walking and fast gait keep the same alternating phase across transitions.
The added motion does not introduce separate collision or reset a player's
double jump or camp rally. Ground contact in this pass means visible toe
height through the planted phase; it is not full terrain-aware foot locking.

## Verification

`tests/cheeks_gait_qa.gd` compares the actual skinned toe shells over stance
and swing and loads two independent playable Cheeks through Main. Contact
height variation was about 71 mm → 6 mm in walk and 111 mm → 6 mm in run;
the planted-to-swing gap is approximately 36 mm in both cycles. The Godot
clip preview uses the actual imported playable model on an isolated stage.
Uneven snow and physical devices are not verified.
