# Rusty's loading bay — ordinary repeatable job

Owner direction: small repeatable character-specific work, predominantly one
or two gold, exploration and physical action without a permanent HUD guide.
Rusty is the already-authored adult working rat in Lantern Town, not a new
character, a Tarot beast, or an altered capture/model asset. His existing
native crate work path between woodpile (10.2, 4.4) and the street store
(6.2, 47.4), carry routine, actor model, original voice and existing stack
remain unchanged. The first existing static stack is explicitly referenced
without changes to its mesh, transform, or collision.

## Gameplay

When nearby and Rusty has an ordinary randomized offer, accept using the
normal Interact action. The existing detailed wooden crate 02 model becomes
a loose physical crate beside the original woodpile. Approach from the side
opposite the pile and shove with Interact. Four short actual collision-body
moves of 0.65m load it to the pile. A wrong-side, obstructed or duplicate
edge does not advance the job; an authenticated non-owner cannot move it.
Walk behind it as it goes. Rusty squeaks and plays his existing reaction
on turn-in; receive one gold, never a carry-item or shop purchase.

Real terrain/support/overhead/player clearance surveys admit a local lane
only when the actual worker, viewer and original pile are nearby in 3D.
The selected west lane is offset beside his authentic work position. Each
native body sweep is collision checked again against scenery and stall
colliders, including within-segment clearance. Other authored directions
may be rejected; no arbitrary fallback point or collision override.
Physical art uses the original crate mesh at a normalized size, with short
visual slide easing both locally and on authenticated guest projection.

Accepted owner, lane and completed shoves persist through the normal
ledger/save, including final placement pending return. Static crate is
leased only within 22m of its real owner; departure clears physics and
art while the lightweight accepted target, normal active timer and paid
compass remain. Returning remounts the same saved stage. Nearby other
players can see the physical crate but cannot progress the private claim.
No distant ray scans; local survey cache keyed per actual body, failed
mount retries bounded. Offer remains random, only accepted quests appear
in journal, 600 active seconds expiry, repeat cooldown and ordinary
personal wallet. No auto compass selection.

Native test uses the complete authored Lantern Town land, buildings,
street, stalls, real loading stack and original Rusty actor. The two-
process ENet test sends actual guest input and verifies private journal,
paid compass and host-authoritative physical movement and wallet. Local
test uses actual native player walking between shoves. Explicit
checkpoint-like relocation exercises vertical/horizontal departure and
saved phases without claiming complete world traversal. Headless source
test only, not physical-device, rendering-performance or release evidence.

Run `GODOT_BIN=godot tests/rusty_loading_side_job_lan_qa.sh`.

## Exact native verification

All **73/73** focused checks passed without runtime errors or warnings:
local 33/33, actual ENet host 30/30 and guest 10/10. The surveyed west
lane is (7.28, 0.033176, 3.35) to (9.88, 0.050479, 3.35); the original
work stop has native access and Rusty reaches it beside the loaded crate.
Real obstruction and wrong-side tests fail closed, local actual walking
reaches the next push position, and the authenticated non-owner B cannot
advance a remote claim. Real guest visual disappears on vertical departure,
journal remains, visual remounts on return; both partial and completed
physical stages save/restore with exact placement. Native turn-in pays
one gold and no other seat, actual reaction plays, replay blocked. Local
repeat, pause and 600 active second expiry all verified. Existing local
localization regression 30/30 and scheduler contract 33/33 also passed
(the older scheduler fixture reports ObjectDB/resource cleanup on exit).

The older full-world save test was not a valid run: required QA_PHASE was omitted and concurrent heavy full-world startup exited before any test result. It is excluded from the successful scoped counts; complete assembled-world save regression remains unverified.
