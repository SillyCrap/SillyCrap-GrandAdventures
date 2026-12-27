# Ordinary side job — Moo Shu’s patrol partner

**Character and place:** the real ordinary yak Moo Shu pulling Officer
Brock’s Honey Patrol wagon on its authentic authored Lantern Town
street circuit. This is not a combat enemy, capture beast, Tarot
character or a playable character unlock. No new vehicle, animal,
location, model, rig, animation, patrol route, or paid item is
introduced. No substitute yak or unrelated animal voice is used; the
existing native yak motion and caption/emote path remain in place.

**One gold**, repeatable. When a real moving patrol is nearby, Moo Shu
may privately offer a quick walking companion job. The player walks
beside him, on foot, while he pulls the wagon. Two four-metre stages,
then report back to him; his familiar reaction and reward sound
complete the job. An unaccepted offer appears only through the existing
private wiggling anime exclamation and normal random offer lifetime.
An accepted job enters the owner's journal for the remaining ten
minutes of active play and uses the ordinary repeat cooldown.
A player may explicitly spend an existing map fragment on the actual
moving Moo Shu; there is no automatic compass or imaginary marker.

## Physical objective and authority

The read-only job requires the authentic mapped Moo Shu yak actor and
its actual Folk.patrol / HoneyPatrol relation, with Brock riding the
existing wagon seat. It only offers while the native patrol is
moving and the yak is present. It does not change the parked/boarding/
patrol schedule or force departure. Neither does it move the player or
the yak. During each accepted leg both the real patrol-distance advance
and the accepted controlled seat's actual grounded forward body
displacement must contribute a matching minimum. The player must
stay to one side of the yak (1.6–4.2 metres), within 2.6 metres
alongside, with unobstructed line of sight. Standing still, sitting on
the wagon, cutting through the shafts, following on a different
elevation, teleporting or arriving at a distant target cannot grant a
leg. A partial leg is discarded when the resident actor/route or the
player leaves the allowed pocket. The short straight-street leg can
be resumed; completed legs persist and can be finished on the next
actual patrol. Cutscenes, missing seats, death, pause, save/load or
invalid guest control do not preserve transient pace. No scene art is
loaded for the job. Only the accepted seat reads the nearby actor and
native patrol; unaccepted/offscreen jobs have no global scanning.

The existing actual host/local quest schedule remains the sole owner
of accept, phase, expiry, repeat and payout state. LAN guest input
arrives through native authenticated movement and interaction; private
journal, wallet and paid compass projections use the existing
authority RPCs. No changes to original police gags, shop input,
wagon/territory, original Honey Patrol occupation or camera. No release.

## Focused native test

Run tests/patrol_side_job_lan_qa.sh godot from an already-imported
Godot 4.8 project. The test constructs the ordinary native Lantern
land, original paved square, Canal Street, actual bridge/market yard,
authentic Moo Shu and Officer Brock, existing HoneyPatrol wagon from its
normal builder, original story map state and quest controller. It
calls the real board() entry to start the scoped route rather than
wait the routine's random 70–110 seconds. It does not reposition the
player or the yak after the initial test staging: actual input-driven
Stiffles and authenticated ENet Larry walk alongside the natural
native wagon and grounded yak. Negative checks cover the parked
offer, early turn-in, standing still during wagon movement, wrong
guest-owner seat, saved progress/invalid transient state, cutscene,
duplicate payout and post-completion map target. The guest selects
the actual quest through the real paid map guide RPC using one
existing fixture map fragment. The host charges only that fragment
and only rewards the accepted guest seat. Tests are scoped native
physics and ENet, not full-world streaming or rendered/device
playtesting. The audio resources are the existing game assets; no
additional sound is made for this quest.

Final candidate Godot 4.8 scoped checks: **54/54** (25/25,
authenticated ENet host; 9/9 real guest; 20/20 local Stiffles).
Both actual escort legs completed with forward key/analog input and
native physical displacement, following the genuine wagon advance.
The previous four terrace/market jobs passed the actual local
regressions (Ralph/Belton 21/21; Walter/Casey 10/10).
The scheduler contract remained 33/33. The existing standalone
scheduler fixture can emit audio-autoload cleanup warnings on its
immediate exit (same storm/wind ambience resource-retention warnings
reproduced against the unmodified preceding source); no gameplay or
script error from the new quest. The native patrol gameplay/LAN
processes themselves are clean.
