# Meltwater Sluice Lab

Standalone Godot pilot. It is **not installed in the game** and does not change
any existing route, river, save or collision. Run the lab as its own project:

```sh
godot --path tools/prototypes/meltwater_sluice/lab
```

Press **E** or click the wooden gate. Closing it retains upstream head.
Opening it lifts a real collision body and meters flow into five downstream
cells. The source is a finite elevated snowmelt header. The outlet drains
the last receiving cell. Restart the scene to refill the header.

The downstream water now renders as one continuous strip with irregular
gravel banks. It uses the measured water levels and narrow interpolation
zones at the cell boundaries, with a separate surge through the gate only
when water is actually flowing there. Surface foam responds to simulated
current at the banks and discharge at the gate. Foam and the small waves
are visual effects, not a separate two-dimensional fluid solver or
detailed per-rock eddies. No screen-read or compute shader is needed.

The wooden float is one unrestricted rigid body. Four points sample the
local depth, water height, and current. Buoyancy and drag act at those
points, so the float can tip, turn, settle, and drift sideways before
going downstream. There is no scripted track.

```sh
godot --headless --path tools/prototypes/meltwater_sluice/lab --fixed-fps 60 --script qa.gd
```

The QA opens via the public E path, checks physical gate lift/reclose,
held depth, downstream arrival and outfall, one continuous wet reach,
and the moving rigid body. It also adds an off-center impulse and checks
recoverable roll/yaw instead of prescribing it. In desktop Godot 4.8:
10.99 m wet reach, 7.93 m float travel, 13.70° roll and 15.26° yaw under
the nudge, then upright settling; conservation error below 10⁻¹² m³.
The lab does not establish live-map, phone frame-time, or LAN behavior.

Press **R** to drop a granite stone into the headpool. A single impact
emits a splash and ripple; the submerged stone displaces water without
adding mass. Shallow water lets the bed and its moving caustics show through.

```sh
godot --headless --path tools/prototypes/meltwater_sluice/lab --fixed-fps 60 --script res://impact_qa.gd
```

The native test measured a 0.112 m rise, no change in water volume, and
the original level after the stone was removed. The separate honey test
project is an untuned copy, not a change to the game’s honey.
