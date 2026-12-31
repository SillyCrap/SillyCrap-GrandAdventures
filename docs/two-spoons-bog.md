# Two Spoons Ice Cream: Honey Bog approach

The first station is on the existing side yard on the Jade Valley approach to Honey Bog, at `(-162,-31.15,-40)`. Walk off the existing trail onto its short stone spur. The main boardwalk is untouched. There is a solid shop shell, separate lit approach sign, owner's wagon, parked draft animal, local station attendant, and torn “Where is Karlson” notice behind the shop.

The map pin appears on a grounded visit. The original Officer Brock and Moo Shu still have their own town route. The snowy outpost keeps its separate milk stop and patrol gag.

## Arrest animation

In [the Dec 31 change](https://github.com/SillyCrap/SillyCrap-GrandAdventures/commit/eb9dfecb33e577e36604ae6c0e38ea3568729cfb), the local officer watches the lane and turns toward a nearby customer. Pay one gold for honey milk and the officer calls it bribery. The buyer braces, gets scooped up and sails onto the open walnut step. The step dips under the rider while the yak drinks. The officer says “Time's up!” as the rider hops back to the counter.

| Beat | Time from payment |
| --- | --- |
| Approach and scoop | 0–0.65 s |
| Throw | 0.65–1.25 s |
| On the wagon | 1.25–3.25 s |
| Release and return to control | 3.25–3.80 s |

The host checks the buyer’s collision shape in both directions before charging that player's wallet. A blocked path costs nothing. Other players keep control. The original balloon joke, shop art, rear poster and trail remain in place.

## Verification

- In Godot 4.8, `tests/two_spoons_toss_qa.gd` passed 37/37 using the imported station, wagon, crew and hero models with collision stand-ins on a flat spur. Both sizes measured 120 frames aboard at 60 Hz. Checks include paw reach, deck compression, drinking, ribbon movement, obstructed landings and interrupted custody.
- `tests/police_counter_service_fixture_qa.gd` passed for both counters using simulated players and isolated services. The wagon rolling test passed 98/98.
- Earlier Main tests covered real trail access and payment before the animated throw. Repeat `tests/police_stations_main_qa.gd` and `tests/cloud_pedestrian_boarding_and_custody_main_qa.gd` on the current game. Check camera framing, clipping with tall characters, a remote buyer and a nearby second player on LAN. Physical Android and Windows playtests are open.
