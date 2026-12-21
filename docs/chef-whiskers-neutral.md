# Chef Whiskers: neutral mesh, paws, and fur proof

The playable chef and town NPCs still use their stock asset. This isolated
prototype removes the fused paw from the cheek and closes the new cut
boundaries. The hat, expression, tail and reusable body geometry retain
their original textures. It is not a full-body remesh.

Both shoulders, elbows and wrists can bend independently from the T-pose.
Each paw has a new closed mesh with four rounded toes and a central pad.
The forepaw shape uses the [University of Minnesota veterinary anatomy
lab](https://vanat.ahc.umn.edu/carnLabs/Lab04/Img4-16.html) as a reference;
its upright rest pose is stylized. The paw colors are sampled from the
original scan's cream toes and dark tabby stripes. The short fur overlays
the clean surface rather than defining its shape. Two spring guides per
paw move the tuft tips, not the skin or paw pads.

## Reproduce

Requires Python, NumPy, Pillow, SciPy, and the project's Godot version.

```sh
python3 tools/rig/rebuild_chef_neutral.py assets/models/folk/cat_frantic.glb /tmp/chef_neutral.glb
CHEF_NEUTRAL=/tmp/chef_neutral.glb godot --headless --script res://tests/chef_neutral_rebuild_qa.gd
```

For screenshots, omit `--headless` and set `CHEF_NEUTRAL_DIR` to an
existing output directory. The generator rejects output inside assets
and verifies the exact source scan. The native test checks all 22
skin binds, independent arm motion, a fixed head during arm flex,
weighted fur tips, motion lag, settling, and a teleport reset.

## Before shipping

The stock clips have not been retargeted. Next: finish the underlying
body mesh and coat joins, extend the fur selectively to ears/cheeks and
tail, and validate actual walk, run, jump and Honey Slap in split-screen.
Keep the original costume silhouette and tabby marking placement, and
check Android/Steam Deck performance before enabling full-body fur.
