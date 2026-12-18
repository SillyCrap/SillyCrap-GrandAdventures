# Jadeite Exchange shuttle calls

Every stop on the five running lines has a proximity sensor. Step onto
the boarding area to call that line's cart. Each line has its own cart
and queue; there is no switch that runs one wagon across unrelated
tracks. Calls for the same cart are served in arrival order. Leave the
platform to cancel a pending call; stay or step back in for a new one.

An empty pickup reaches up to 13 m/s and brakes into the platform. Once
there, a cart gives the waiting group five seconds to board. Riders
still get the previous 8 m/s profile, the normal boarding settle time,
and time to dismount before it moves again. The existing 14-second
idle return still applies when there are no calls. Repeated ticks from
one waiting player do not enqueue duplicates.

The local/LAN host decides arrivals and drives the real moving platform.
LAN guests mirror distance, speed and stop through the existing
20 Hz snapshot and do not independently dispatch a cart. Both devices
must be on the same build (LAN protocol 2). Wheel squash lives on the
visual mesh sleeves and preserves rail contact; transient sparks use a
small batched pool per cart, with no new collisions or lights.

## Local regression

Run from the Godot project root:

```sh
godot --headless --fixed-fps 60 tools/qa/cart_dispatch_qa.tscn
godot --headless --fixed-fps 60 tools/qa/cart_lan_qa.tscn
```

The first test covers actual character bodies, proximity order, arrival
windows, canceled calls, two riders, express vs riding speed, and live
wheel feedback. The second uses real ENet over loopback; it verifies the
guest follows authoritative snapshots without running local trips.
