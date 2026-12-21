# Procedural terrain dressing
Glacier Overlook is the first live region. Authored trails, gate, rivers, structures, and the surrounding world heights are not generated. The generator places optional cosmetic detail around them by reusing the art bank.

- `TerrainDressingLayout.plan` takes region bounds in world XZ, a seed, a terrain sampling function, a footprint-clearance function, a cap and an optional bank callback. Supply a separate seed and clearance rules per authored site. Sampling returns height and the normal's up component; unavailable ground returns a non-finite value.
- Sparse tree crowns, sheltered snow bushes, elongated snow clumps, larger rock and small gravel are separate placement families. Grass and grit share the same ground-variation field; the Glacier terrain shader uses that field to color dirt and snow without a decal surface. Near a bank the classifier runs extra candidate lanes. The water is still excluded, not filled with props.
- Ground fitting probes the lower vertices of each mesh against the visible terrain. Props whose footprint crosses a cliff step are dropped rather than buried or balanced on an edge.
- Keep pedestrian routes, fall sheets, docks, stairs, landmarks and puzzle elements clear. Changes are batched and camera-culled by cell instead of added as individual physics bodies. Place major collision rocks and structures by hand.
- Verify a matched trail/shore camera and live approaches before enabling another region. The first pilot does not establish phone or Steam Deck frame time.

Unit test: `godot --headless --path . --script res://tests/terrain_dressing_layout_qa.gd` checks repeatable placement, seed variation, protected footprints, tree spacing, all six families, the global cap and the denser bank profile.

Gameplay regression: `godot --headless --path . --fixed-fps 60 --script res://tests/glacier_live_sluice_qa.gd`.

The legacy Tarn hillside placements are also fitted to the rendered surface.
For the multi-trunk pine asset this checks the individual trunk feet, narrows
the group where needed, and omits stands that would still bury one canopy,
clip the trail, or stand in water. Legacy shrubs, boulders, and ground mats
use mesh contact points. No random placement outside the Tarn hillside changes.
