# Quiet real rail and rope-bridge atmosphere

Owner requested atmosphere from actual moving minecarts and strained rope bridges. This patch uses the real Jade Shuttle's existing physics/state and the original bridge's built deck, load location and sway; it does not add another ride, alter a route, create a fake prop or change geometry, art, input, physics, dispatch, animation, Main, UI, Sfx or protocol. Native base independently checked at `f638b0722a8fb3c03e361ac398c0cc1cedb31232` (both source preimages and all four exact audio blobs).

## Rail shuttle

The real `JadeShuttleCart.build()` adds one tiny audio observer at its actual `RollingOreWagon` axle (local Y .31). Actual host `_advance` emits a continuous observed step following native speed/pose; existing station/dispatch/settle/arrival state is not altered. Guest `_guest_tick` uses the already received five-field authoritative host sample and actual continuous interpolated pose only. A jump/snap (including initial join) cannot generate a brake or fictitious motion; stale motion stops after .23s without actual displacement. No new RPC.

One reusable local 3D wheel-rattle player per audible cart moves with its axle, only while the actual cart is traveling, moving and above .35m/s. The three nearest active cart sources to the one actual device output listener are selected, not a mix per passenger. Native SFX volume eases from quiet to audible (-25→-11dB, starting -34dB) and pitch .72→1.30 with speed; normal cart 17.5m/s, descent up to 27m/s. Range 23m, unit 3.5, no artificial Doppler, no added global bass. Stops at rest, private scenes/menus/cutscenes or listener loss. The short rail brake is triggered only by observed cumulative actual speed drop (at least 1.15m/s after actual rolling) or the real arrival after significant travel, with 2.1s refractory and acceleration re-arm; no repeated stop, join, snap, menu resume or fake cart movement. Sound is independent of original visual rail contact/sparks.

## Rope bridge

The authentic `RopeBridge` deck remains its original StaticBody3D/collision shapes and existing visual plank dip/sway loop. A separate sparse .12s physics-time observer considers only bodies actually near the deck. Actual grounded host actor feet must have a short support ray hit that **same** bridge collider, upward support normal and real foot height; nearby other floors, flying/jumping bodies, hidden/dormant actors and host puppets do not count. A guest visible puppet may present load only when its actual projected feet physically sit on the real bridge collider and are not vertically airborne. This presentation does not alter ownership, gameplay or collisions.

The observer uses the original .22-per-body dip coefficient at genuine loaded deck points, less tension toward anchors, actual weighted load shift/centroid and existing wind sway change. A sparse strain threshold emits one of two authentic weighted rope/timber creaks from the closest actually loaded deck location, with a 2.2–3.0s minimum interval. No regular footsteps or creaking every tick, nor any unloaded bridge sound. Stationary stable load stays silent after the first load; shifting real weight produces intermittent creaks. Range 18m, unit 3.2 / gain -17→-10 dB, positive subtle pitch. Both transport sounds use existing SFX bus, ordinary quiet spatial behavior, existing native cinematic guard, first real local listener, menu/realm/dungeon gates. They do not change the sound settings or play private scene audio for a remote seat.

## Four exact existing main assets

Separate audio asset slice supplies real metal rolling/rail slowdown and weighted rope/oak recordings and provenance. All four exact tested Git blobs independently matched current main:

| File | Blob |
|---|---|
| minecart_wheel_loop.ogg | 70c6374eb643b881166215d2dfa085e1785795e9 |
| minecart_brake.ogg | 485b4ea0a404d1667bfb802525395d9e5e9badb0 |
| rope_bridge_creak_01.ogg | d8f61328f891fe7f8b24e71e885070613cd3c5c8 |
| rope_bridge_creak_02.ogg | b00303cda5ebc2fc752473d2b05aa28237b4b3d8 |

The helper treats absent assets as silent, never a generic replacement; actual movement continues. No asset is duplicated or reuploaded by this integration.

## Scoped evidence

Native Godot 4.8 **34/34** clean; source **14/14**, canonical changed script names NAMES OK. Run `python3 tools/qa/transport_foley_scope.py` in the real checkout. Test imports all four exact OGG files, plays real native AudioStreamPlayer3D/Sfx pool, builds full actual production Jade Shuttle and original pre-patch cart in an independent short rail fixture (lightweight material stand-ins, real wheel-contact helper), and compares native state/pose every movement tick. Native route, arrival, reverse, speed/gain/pitch and brake, idle/guest snap/stale/interpolated motion, output camera/private scene/cutscene/menu gates and three-loop cap are exercised. Actual original RopeBridge mesh/collision build plus real native CharacterBody3D support verifies true weighted first creak, exact one more sparse creak during real movement, stationary silence, nearby other floor rejection, host stale-floor puppet rejection, guest grounded presentation vs airborne proxy, quiet positive-pitch spatial settings. Source verifies original route speed/pose/control/network state methods and entire existing bridge visual dip loop unchanged. Native evidence: `qa_evidence/transport_foley_native_34_of_34.log`.

Actual whole assembled-world routes/bridges, every character, physical speakers, real LAN sockets and device playthrough were not tested here; the fixture uses a real short rail and 12m rope bridge, not the entire campaign. No new release.
