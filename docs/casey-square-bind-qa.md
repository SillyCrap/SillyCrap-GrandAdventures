# Casey: square bind-pose prototype

This branch does not replace the playable model or modify the live walk. The original right foreleg's bend was visible even with animation off. The new candidate puts the front and rear pairs on a common floor, reworks the right foreleg's baked contour and flattens its sole, preserves the original UV and material data, and preserves the separate props. The left side provides shape reference, not replacement texture.

1. Generate from the current axial rig: `python tools/casey/neutralize_square.py assets/models/folk/casey_overdrive.glb assets/models/folk/casey_square_bind_qa.glb`.
2. Import in Godot and run `godot --headless --script tests/casey_square_bind_qa.gd`. Isolated front and rear bends passed on both sides without moving the opposite hoof. In the neutral mesh the four sampled sole bands sit within 0.00075 model units of one another.
3. Before using it for gameplay, retune the normal walk without the deep sprint buckle. Check the visible soles and right-foreleg tuck from both sides through a full walk cycle, then take the actual split-screen and sprint regression. Do not swap this asset into the playable model before those checks.
