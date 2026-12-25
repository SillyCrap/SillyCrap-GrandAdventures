# Thief Cat wanted notice — owner art (2026-12-24)

Owner uploaded `wanted Poster.jpg` directly to the game concept Drive folder on Dec 24 23:27 UTC. The source JPEG (1,728 × 2,304, 581,899 bytes; SHA-256 `de20cb10c86f5b6b825b5e25a08474f61c33fd5577d5e22ba3d875fb73f01c36`) is preserved byte-for-byte in `assets/scenery/two_spoons/thief_cat_wanted.jpg`. The child's original red/black lettering, pencil annotations, and illustration are intentionally unaltered.

## World placement

- Two Spoons Honey Patrol counter, on the rear alongside the original Karlson notice: local (-0.45, 1.38, -2.263), yaw π, 0.70m wide with its own timber backing. Karlson remains untouched.
- Opposite face of Two Spoons' existing roadside advertising board, inward from its wooden border: local (0, 0, -0.086), yaw π, width limited by the supplied board dimensions. The original advertisement/title and lighting are retained.
- Both use a tessellated 24×32 sheet, differently phased creases, raised lower corners, two browned-brass tacks, complete UVs, roughness, genuine lighting and a single shared source-resolution runtime texture with mipmaps (original JPEG untouched; no import configuration edits). No extra colliders, navigation changes, quest flags, or terrain edits.

## Native verification

Godot 4.8.stable headless scoped fixture `tests/thief_cat_wanted_notice_qa.gd`: **23/23**. Two mounts, original texture reference, dimensions and mipmaps, full UV bounds, 1,536 triangles per sheet, raised corner/fold depth above 4cm, outward-facing normals, fasteners, no colliders, adjacent notice clearance and facing verified. Uses exact station/billboard transforms but not full assembled world. Remaining: inspect both placements in natural play on the full current world and both graphical renderer families. No release.
