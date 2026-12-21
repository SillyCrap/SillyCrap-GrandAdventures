# Jadeite Exchange shuttle calls

Every stop on the running lines has a proximity sensor. Step onto
the boarding area to call that line's cart. Each line has its own cart
and queue; there is no switch that runs one wagon across unrelated
tracks. Calls for the same cart are served in arrival order. Leave the
platform to cancel a pending call; stay or step back in for a new one.

An empty pickup reaches up to 13 m/s and brakes into the platform. Once
there, a cart gives the waiting group five seconds to board. With riders,
unrestricted straights now cap at 17.5 m/s on shorter lines and 27 m/s
on long descents, with a 4 m/s slow zone for the last 7 m into a stop.
The bidirectional speed envelope reduces speed for both horizontal
curves and vertical crests. The normal boarding settle time and
arrival lock still apply. The existing 14-second
idle return still applies when there are no calls. Repeated ticks from
one waiting player do not enqueue duplicates.

The local/LAN host decides arrivals and drives the real moving platform.
LAN guests mirror distance, speed and stop through the existing
20 Hz snapshot and do not independently dispatch a cart. Both devices
must be on the same build (LAN protocol 2). Wheel squash lives on the
visual mesh sleeves and preserves rail contact; transient sparks use a
small batched pool per cart, with no new collisions or lights. Faster
occupied runs add a few more sparks. Pale and amber anime streaks and a
small FOV pull use each rider's own camera layer and fade out when the
ride slows. A pet standing at the trackside doesn't get the overlay.

## Local regression

Run from the Godot project root:

```sh
godot --headless --fixed-fps 60 tools/qa/cart_dispatch_qa.tscn
godot --headless --fixed-fps 60 tools/qa/cart_lan_qa.tscn
```

The first test covers actual character bodies, proximity order, arrival
windows, canceled calls, two riders, express vs riding speed, and live
wheel feedback, a two-way sharp curve, the station crawl and overlay
isolation. The second uses real ENet over loopback; it checks the guest's
speed and arrival follow authoritative snapshots without local trips.
`tests/jade_secret_rail_qa.gd` covers physical boarding, dismount and
riding each of the two secret routes in both directions. No device-speed
or Wi-Fi playtest is implied by the loopback fixture.
