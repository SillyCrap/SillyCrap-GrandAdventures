# Larry's eyelids

Larry's imported idle/sit expanded detached purple shells from 2.5% to 100%
scale. A shell moved only with its dedicated bone while the exposed eye
art also deformed with the head and neck. The result was a popping shape,
crossing the socket on the close and leaving pieces of the pupil exposed.

The playable rig hides those old meshes and puts a thin purple sweep on
a bounded copy of its actual skinned eye geometry. The copy keeps the
original bind, weights, and texture coordinates; only the eye color in
the swept area changes. It shares one geometric mesh among clones, and
each player has a private closure value and clock. It closes for sleep,
opens again on waking, and blinks independently of the movement clips.

Run tests/larry_blink_qa.gd in headless Godot to verify all five local
rigs, source bindings and weights, gradual closure and reopening,
independent players, and held sleep closure. The shader's visual proof
uses the native Compatibility renderer on the playable model, not a
hardware or frame-rate benchmark.
