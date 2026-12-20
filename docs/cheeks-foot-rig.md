# Cheeks: independent grounded feet

This is a mesh/skin pass, not a claim that the old stride or rally animation was redesigned.

- Original `assets/models/folk/cheeks.glb` checked against live Git blob `de9c16d7346f6ac9733d25f94d168d59856a9723`. Candidate blob `b72730eef66e0bdd4bed41ecc860c9be77ccc486`.
- Compared neutral views and low cutaway maps. The textured scan had non-anatomical flat floor scraps 0–2.7 cm above model origin, one of them spanning the gap between both feet. Removed 31 mapped triangles (6,865 → 6,834), leaving all original UVs, materials, accessories, rig nodes and clip keys alone. No global smoothing or stamping a flat plane over the toes.
- With the debris gone, welded-position connectivity identifies two separate lower feet. Repainted 186 left / 208 right foot-region vertices, feathered toward the original shank influences. The average same-foot influence in core contacts went from 58.1% / 53.9% to 100% / 100%. Respect the recognizable avian three front toes and independent lower-foot articulation; the stylized arms and silhouette remain. Anatomical reference: [University of Kentucky avian skeletal notes](https://publications.mgcafe.uky.edu/files/ASC202.pdf).
- Godot 4.8 native scoped test `mini/tests/cheeks_rig_qa.gd`: 16 matching bones and neutral transforms, all eight embedded clips have identical track paths and key values, 31 faces removed, fully owned independent contact vertices. Rotating the left foot moves its own toe and leaves the right stationary. Current `animations/walk/cheeks.res` unchanged.
- Godot Main fixture with the current Pet, NPC, Folk, Game, Main, Specials and Chick Camp scripts: the existing P2 rally test passed. Ten original squad chicks reached and saluted, P1 couldn't trigger it, cooldown and timed release passed, and the original NPC came back after leaving Cheeks. A normal import warning on unrelated cached assets and ordinary shutdown resource warnings do not establish clean fresh-world import.
- No scripts, mechanics, collider, cast, edition exports, or camp changes needed for this swap.

## Second pass: keep feathers and face out of limb motion

The floor-cleaned blob b72730e is the fixed input to the [second repaint](../tools/rig/repaint_cheeks_neutral.py). The right arm and both original accessories stay intact. At a 25° bend the left shoulder comparison falls from 7 to 3 overstretched edges; forearm and left shin fall from 5 and 9 to zero. The megaphone still follows its original forearm and the cap no longer drags with it. Geometry, UV, tangent, normal, skeleton-rest and baked clip values remain unchanged.

Run the [A/B deformation check](../tests/cheeks_feather_qa.gd) after importing the exact foot-only GLB as `res://assets/models/folk/baseline.glb` in an isolated fixture. The [native Main drill check](../tests/cheeks_player_drill_qa.gd) also passed: same ten chicks, P2 action, P1 input isolation, cooldown, release and returning the original leader to the roster. This is weight cleanup, not a fresh mesh or retarget.
