# Frostbite weathered grass pilot (ART-11)

The playable east approach to Frostbite Monastery has three small wind-combed tussock patches on the south side. The field uses the title’s layered opaque blades, recolored for alpine ground: muted green roots and lightly dusted tips. These aren’t grass cards, physics objects, snow decals, or a new terrain material.

The pilot uses original heightfield triangles for its rendered roots, then ray-checks the matching live mountain collider. Candidates stuck under props, on steep ground, or within 4.75 m of the approach centerline are rejected. The paved court, snowball yard, and trail retain their original assets and collision.

Each cluster waits for the nearest local seat before building. The three culled batches cap out at 348 standard clumps or 129 low-budget clumps; the latter also reduce blades per clump from nine to five. Mobile and render scale at or below 75% choose the lower budget. Gusts borrow the world wind shader input and keep the individual roots anchored. Hidden patches issue no draws. This is not a planet-wide foliage pass.

Regression: `godot --headless --path . --fixed-fps 60 --script tests/frostbite_windgrass_qa.gd` with a disposable XDG data directory. The optional `GRASS_SHOT_DIR` environment variable captures the rendered comparison from the live map in a non-headless window. Hardware timing and the phone build are separate checks.

Native Compatibility: a paired terrain-only render used the original Frostbite heightfield and material, and rendered the same 348 clumps with the shipped shader. The complete monastery view did not fit the software renderer; the route and five-seat tests used actual Main separately.
