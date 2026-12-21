# Meltwater Sluice Lab

Standalone Godot pilot. It is **not installed in the game** and does not change
any existing route, river, save or collision. Run this directory as a project:

```sh
godot --path tools/prototypes/meltwater_sluice/lab
```

Press **E** or click the wooden gate. The closed gate retains upstream head;
opening it lifts an actual collision body and meters flow into five downstream
cells. The source is a finite elevated snowmelt header. The outlet drains the
last receiving cell. The wooden float is a real rigid body: buoyancy uses local
surface height and immersion, and drag uses local current rather than a path
animation. E again shuts the gate. Restart the scene to refill the header.

The solver uses fixed substeps, makes simultaneous face transfers, and books
source, outfall and remaining cell volume in cubic meters. It is a deliberately
small watercourse model, not a general voxel or flood simulation. The visual
cells and cascades follow calculated heads. No screen-reading shader, compute
shader or platform-specific feature is required; it is a Compatibility project.

```sh
godot --headless --path tools/prototypes/meltwater_sluice/lab --fixed-fps 60 --script qa.gd
```

QA opens via the same E path, checks actual gate lift and seated closure, head
retention, downstream arrivals and outlet drainage, rigid drift through the
opened gate, and conservation including the external source and outfall.
Desktop Godot 4.8 headless; no device, LAN, or live-world validation.
