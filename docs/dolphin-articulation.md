# Angelwing and Seraphic — real cetacean fin and jaw articulation

Both original giant mount assets had 10 bones (chest, head, wing/wingtip
pairs, belly, tail and root), a 3.0417-second fly clip, and existing
painted-eye blink/head-turn support. Their real pectoral fins and fluke
tips were not separately jointed. The Angelwing additionally has a
distinct visible pair of trailing fins; the Seraphic does not.

The same source GLB paths now have 17/15 weighted joints: lower rostrum
jaw, paired pectorals, paired fluke tips, and Angelwing's extra trailing
pair. Every original vertex/normal/UV/index and embedded texture byte
is retained, as are all original 10 binds and all 30 old animation
channel and sampler payloads. Seven/five subtle articulated channels
append to the existing `fly` clip; timing, old wings/body/tail paths,
harness and collision deck are not redesigned. Distant decorative
flyers keep their existing role. The exact previous source GLBs remain
available in Git history.

Reproduce from the prior source:
```
python tools/rig/augment_dolphin.py ORIGINAL.glb AUGMENTED.glb
python tools/rig/dolphin_flight_envelope.py ORIGINAL.glb AUGMENTED.glb
```
The raw binary verification checked positions, normals, UV, indices,
every embedded texture and every original fly key array byte for byte.
Analytic old/new sampled hull comparison over 41 frames: at production
20× scale, Angelwing maximum axis envelope expansion is 0.163m vertical
and 0.042m rear, Seraphic 0.167m vertical and 0.040m rear, no x expansion.
Largest local moving fin vertex displacement is 0.681m / 0.648m,
respectively, rather than movement of the load-bearing deck.

Native Godot 4.8 inspection passed 6/6 checks (both imported joint
counts, original flight length and real new pectoral channel), with
twelve front/side rest and fly-phase views inspected. Scoped actual
production ferry and sky constructors passed 8/8: Seraphic ferry
loads new skin and actual fin track, original eyeblink patches,
unchanged 6×.3×5m saddle collision, and both real sky variants retain
their existing facial modifiers and articulated flukes. Existing
two-ferry service spacing passed (minimum 491.66m between boats;
67.72m scenic freight clearance, 38m conservative requirement).

```
godot --headless --path . --fixed-fps 60 --script res://tests/dolphin_anatomy_qa.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dolphin_service_spacing_qa.gd
```

No world routing, saddle transforms, passengers, dock positions or
user saves were edited. Full scene ground/rock raycast clearance
was not rerun during this scope because full Main loads are scheduled
serially; the prior route geometry and animated hull bounds remain
substantially the same. No release.
