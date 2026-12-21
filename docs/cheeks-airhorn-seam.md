# Cheeks’s first accessory mesh repair

The original source was a single scan: even after welding positional UV
seams, all 6,834 triangles belonged to one component. This pass isolates
the red airhorn, blue valve and silver canister from the player's +X wing
grip. It does not detach the other megaphone, cap, glasses or chain.

The entire original airhorn surface (295 faces), not just the red bell,
is now an independent skinned mesh linked to the existing skeleton. A
closed, triangulated seam repairs the hidden surface on both the horn
and the wing grip. The caps use the existing atlas, and the visible
surfaces keep their original UVs, normals and skin weights. The new horn
is closed at every welded edge; no new open edges remain on the body.
Other pre-existing openings in the scan are outside this pass.

The playable variant still holds the airhorn in the stock clips and uses
the new contact gait. This is mesh preparation, not a new move, loose
prop, or additional object in the level. Wildlife and the camp NPC keep
the original import, and their ten-chick rally stays unchanged.

## Rebuild and check

```sh
python3 tools/rig/split_cheeks_airhorn.py assets/models/folk/cheeks.glb assets/models/folk/cheeks_playable_airhorn.glb
godot --headless --path . --import
godot --headless --path . --script res://tests/cheeks_airhorn_mesh_qa.gd
godot --headless --fixed-fps 60 --path . --script res://tests/cheeks_gait_qa.gd
godot --headless --fixed-fps 60 --path . --script res://tests/cheeks_player_drill_qa.gd
```

Use separate disposable Godot user data for each use of Main. The import
test checks separate visual meshes, the unchanged 16 binds and every
original animation key in eight clips. Main checks the actual playable
variant with two separate seats, the gait/air states and camp rally.
A render with the horn intentionally moved aside is for mesh inspection;
players do not drop the horn in the current game. No physical-device
test or new build.
