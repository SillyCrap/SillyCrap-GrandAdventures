# Chef Whiskers: T-pose and arm rig proof

The stock playable cat and both town chefs still use the existing model.
This off-game proof removes the raised paw from the side of the face, closes
the new mesh cut boundaries, and uses the good paw and striped forearm for
both sides. Reference textures, hat, expression, tail and existing body
stay wherever the old scan is usable. The sleeves are newly shaped, and the
coat-to-sleeve material transition is still a finish pass.

Both forelimbs are horizontal in bind pose, with independently weighted
shoulder, elbow and wrist joints. Each shoulder/elbow is fitted to the
new geometry; each wrist is an added joint. Original face weights formerly
assigned to an arm are moved back to the head/chest. Godot's neutral,
three-quarter and bend inspection passed with 18 skin binds, weighted
vertices on both wrists, and a fixed head during arm-only flexes.

The cat anatomy reference is [Runciman & Richmond on feline shoulder and
elbow motion](https://pubmed.ncbi.nlm.nih.gov/9302614/). The pose is a rigging
neutral for a stylized upright chef, not a real cat stance.

## Reproduce

Requires Python, NumPy, Pillow, SciPy and the project's Godot version.

```sh
python3 tools/rig/rebuild_chef_neutral.py assets/models/folk/cat_frantic.glb /tmp/chef_neutral.glb
CHEF_NEUTRAL=/tmp/chef_neutral.glb godot --headless --script res://tests/chef_neutral_rebuild_qa.gd
```

To capture inspection images, omit `--headless` and set `CHEF_NEUTRAL_DIR` to
an existing output directory. The generator rejects output inside assets
and stops if its exact input scan changes.

The proof intentionally has no stock animation clips: those arm tracks
must be retargeted to the rebuilt shoulders and elbows. Before any swap,
finish the cuff/coat transitions and test the actual walk, run, jump and
Honey Slap with two mirrored chefs. Do not replace the NPC import.
