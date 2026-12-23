# Chef Whiskers: neutral mesh, soft jaw, and cloth proof

The playable chef and town NPCs still use their stock asset. This isolated
prototype removes the fused paw from the cheek and closes the new cut
boundaries. The hat, expression, tail and reusable body geometry retain
their original textures. The underlying chest and shoulder repair was
relaxed across welded seams, and the sleeve openings now sit higher and
narrower. Face, tongue, tail and paws are excluded from the torso edits.
It is not a full-body remesh. The jacket replaces
the old fused coat silhouette with a single sewn garment, including connected
sleeve openings, turned cuffs, an open front and brass buttons. A 60-guide
cloth mesh drives the lower bodice, lining and buttons. The shoulders and
cuffs stay skinned to the rig. The hem and front lag behind a turn, flutter
in wind and settle when it drops. A tapered chest collision proxy keeps
the moving guides outside the torso. The test includes a teleport reset.
The planted feet are stagger-corrected in the actual mesh and at their
pivots, and both forelimbs now share a level shoulder-to-wrist rest line.

Both shoulders, elbows and wrists can bend independently from the T-pose.
Each paw has a new closed mesh with four rounded toes and a central pad.
The forepaw shape uses the [University of Minnesota veterinary anatomy
lab](https://vanat.ahc.umn.edu/carnLabs/Lab04/Img4-16.html) as a reference;
its upright rest pose is stylized. The paw colors are sampled from the
original scan's cream toes and dark tabby stripes. The short fur overlays
the clean surface rather than defining its shape. Two spring guides per
paw move the tuft tips in response to wind only. The jacket, skin and paw
pads do not use the spring. The preview accepts a wind vector explicitly;
the future in-game caller should pass the local `Wind.at(position)` vector
so caves and interiors respect shelter.

The lower jaw now uses a separate rear [feline-style hinge](https://behavior.vetmed.ucdavis.edu/sites/g/files/dgvnsk491/files/inline-files/Morgan%20Weed%20STAR%20Poster%20PDF.pdf#page=1).
The lower teeth and chin follow it while the upper muzzle, eyes, and skull
stay on the head. The jaw has a small constrained wobble under head motion,
not an unrestricted ragdoll. The original tongue rides on the lower jaw
with two soft links. Bounded tip travel and a skull-local upper bite
clearance prevent the previous guide from swinging back into the mouth.


## Reproduce

Requires Python, NumPy, Pillow, SciPy, and the project's Godot version.

```sh
python3 tools/rig/rebuild_chef_neutral.py assets/models/folk/cat_frantic.glb /tmp/chef_neutral.glb
CHEF_NEUTRAL=/tmp/chef_neutral.glb godot --headless --script res://tests/chef_neutral_rebuild_qa.gd
```

For screenshots, omit `--headless` and set `CHEF_NEUTRAL_DIR` to an
existing output directory. Set `CHEF_CLOTH_CLIP_DIR` to a second directory
to capture 81 frames of a scripted 30 fps nod, turn and gust preview. The generator rejects output inside assets
and verifies the exact source scan. The native test checks all 85
skin binds, independent arm motion, a fixed head during arm flex,
weighted fur tips, opposing gusts on stationary paws, settling in calm,
and a teleport reset. The jacket test measured 7.7 cm of hem travel with
a maximum seam-length ratio of 1.081 under its scripted gust and turn.
The mesh generator checks that both sleeves and the bodice share one
connected cloth surface. The scripted mouth check moved the lower-tooth
marker 23 mm, measured up to 4.7 degrees of damped hinge wobble, and
verified that the upper head and hinge position stay put.

## Before shipping

The stock clips have not been retargeted. Next: finish the underlying
body mesh where needed, then validate actual walk, run, jump and
Honey Slap in split-screen.
Keep the original costume silhouette and tabby marking placement, and
check Android/Steam Deck performance before enabling full-body fur.


## Current gameplay source repair (Dec 22/23)
The neutral candidate described above remains a historical, unshipped authoring experiment, not the actual gameplay model. The shipped-source repair on main now has 28 joints, properly fitted visible elbow pivots, eight normalized skin weights, and rebased embedded and separate walk/run translations with all original rotations and timing retained. The full actual two-Chef movement/slap test and scoped NPC tests pass. To reproduce the historical exact-source neutral experiment, extract the original asset from the earlier commit, not the repaired source:
```sh
git show 0ff8373ff23f17996f8eadc3ed8fddd1d78f4544:assets/models/folk/cat_frantic.glb > /tmp/chef_stock_scan.glb
```
Use that exact stock file with the historical generator's existing CLI. For current source reconstruction use `tools/rig/repair_chef_rig.py` against that original asset in a source directory named `cat_frantic.glb`; the honey-carrying variant uses its own `repair_honey_cat_rig.py` instead. See `docs/roster-rig-readiness.md` for current native evidence.
