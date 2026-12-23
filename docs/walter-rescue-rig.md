# Walter's flock and close rescue: real skeletal motion

The original `walter_mini.glb` is an authored 1,275-vertex flying penguin proxy.
It had no joints and the distant flock rolled the entire bird around empty
wing pivots. The new `walter_mini_rigged.glb` preserves all original vertices,
triangles, texture data and UVs, adding 13 weighted joints for the body, head,
lower beak, paired flippers/tips, paired feet/webbed toes, and scarf tail/tip.
Flock animation now moves the actual flipper membranes independently; the
original proxy remains available as a fallback.

Larry's three near-camera rescue birds now use the existing full-resolution
`walter_playable.glb` with genuine 16-joint skeletons rather than the cheap
proxy's shader flapping. The full scan's anatomical web-foot contact is used
for each distinct strap point, while the existing rescue clearance plan,
vertical pickup, across-mountain carry, landing, abort behavior and fog
remain unchanged. Three birds flap their actual skeletal wings independently,
with a small forearm follow-through. The old mini shader remains a fallback
only if the full skeletal asset cannot be resolved.

Rebuild the distance proxy:
```
python tools/rig/rig_walter_mini.py assets/models/folk/walter_mini.glb assets/models/folk/walter_mini_rigged.glb
```

Godot 4.8 native production-class QA:
```
godot --headless --path . --fixed-fps 60 --script res://tests/walter_rescue_flock_rig_qa.gd
```
Ten checks passed: real resize-free rescue planning, all three full skeletons,
independent flap pose, each measured foot anchor within 3 mm of its cargo grip,
the unmodified flight landing at its original destination, and the actual
distant flock loading the 13-joint proxy with weighted independent flippers.
This is a scoped production-class fixture, not a complete mountain
walkthrough. The regular NPC and playable Walter face articulation is a
separate ongoing pass and is not claimed complete here.
