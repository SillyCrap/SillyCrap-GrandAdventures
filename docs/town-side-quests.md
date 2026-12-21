# Town side quests: give every stop a reason to exist

**Owner direction:** Towns should be useful, not just detailed. Give honey, gold, and the things players find an actual purpose. These are proposed quest loops, not live features.

- **Honey is a supply.** Trade it, deliver it, or turn it into a useful item such as honey milk. Make the choice visible before it gets spent.
- **Gold is what pays for things.** Award it for work and give it somewhere worthwhile to go: the existing shop, a useful service, or a local upgrade. Keep the existing shop prices unless testing shows a reason to change them.
- **Items have jobs.** Name a recipient or use when the item is found. No generic pickups that sit in inventory with no payoff. Give tangible feedback at the handoff: an open shutter, a lit stall, a refueled wagon, or a route sign appearing.
- **Keep it optional and readable.** Aim for a short clue, a nearby detour, and a satisfying return. State the cost and reward. Verify saving and split-screen: who owns the item, who gets the payout, and what stops duplicate turn-ins. Do not lock traversal or essential healing behind optional tasks.

## First candidates

| Town | Small local job | Use and reward to test |
| --- | --- | --- |
| Lantern Pass | Bring a jar of honey to the innkeeper on the market lane. | Turn the jar into honey chestnuts for the cold trail. Completing the delivery earns gold the player can spend at existing stalls. Show the food benefit clearly before the handoff. |
| 2 Spoons | Bring honey milk to refuel the mule at the roadside station. | The mule gets back to work and the player earns gold. Keep this helpful delivery distinct from the separate gag where trying to pay the cop looks like a bribe. |
| Pirate Cat Docks | Retrieve the quay’s missing cargo sling from a nearby path. | The dock crew uses it to hoist a real crate, then pays gold. No dolphin boarding, Part II unlock, or dependency on the main route. |

Prototype one complete loop before copying it to every town. A reward must work and an item must be used before a quest counts as complete.

## Expansion backlog

Design only. These are optional missions, not a promise that the quest, reward, or unlock already works. Existing props and activity hooks are starting points; extend them rather than placing a second copy beside them.

| ID | Where / quest | What the player does | What changes / proposed reward |
| --- | --- | --- | --- |
| SQ-01 | **2 Spoons: The Mule Runs on Milk** | The scoop clerk asks for a honey milk carton. Find the delivery carton at the nearby supply stand, then pour it at the mule’s feed trough. | The mule gets up and the cart pulls to its marked bay. Gold for the delivery. No payment to the cop and no change to the separate bribery gag. |
| SQ-02 | **Lantern Town: Keepie Uppie** | Join the plaza kids and help keep their balloon off the ground until it reaches the last chalk mark. A dropped balloon resets the rally, not the quest. | The kids cheer and keep playing. A small first-clear gold prize; replays are for fun. Build on the existing balloon game, not a duplicate. |
| SQ-03 | **West Pass: Signal Through the Snow** | A trail keeper hands you two spare lanterns. Carry them down the existing switchbacks and hang them on empty brackets at the confusing turns. | Those two lights stay lit in that save and mark the route back uphill. Gold for the work. The trail remains usable without the lights. |
| SQ-04 | **Chick Camp: Ten-Hut!** | Lead the existing squad through three marked drill stations. Give the rally command at the end and wait for all ten chicks to salute. | Earn a camp badge and first-clear gold. Candidate Cheeks unlock only once roster progression ships; lend the rally command for the drill so nobody needs Cheeks to start. |
| SQ-05 | **Glacier Overlook: Float, Don’t Sink** | At the sluice, open the gate to send a marked float downstream and catch it in the lower basket. Try the gate again if it bypasses the basket; water and ice keep moving normally. | The keeper mounts your float beside the gate and pays gold. Reuse the working sluice; no character-specific movement required. |
| SQ-06 | **Honey Bog: The Great Tadpole Roundup** | Guide three wandering tadpoles into a nursery pool using stepping stones and a honey lure supplied by the keeper. Walking too fast scatters them briefly. | The nursery stays populated and the keeper pays gold. Candidate Ralph unlock later; any character can complete the task. |
| SQ-07 | **Boots & Pants: Sound Check** | Find the loose floorboard by following a squeak across the walk-in dance deck, wedge it in place, then copy the DJ’s three dance cues. | The crowd joins in, the floor stops squeaking, and free-play dance cues stay available. First-clear gold. |
| SQ-08 | **The Spires: Return to Sender** | Collect a penguin’s windblown mail and deliver it to homes on both gorge walls. Use the walkable crossings; the flight line is a faster optional route, not the only solution. | Mail appears in the recipients’ slots and they pay gold. Wait until both side paths and a safe return crossing are playable. |
| SQ-09 | **Jadeite Mine: The Lamp That Went Out** | A miner gives you a spare jadeite lens. Fit it into the dark service alcove lamp, then follow the lit reveal to recover a dropped tool and return it. | The lamp keeps a small pool of light, without brightening the whole mine; the miner pays gold. Main tracks and exits stay open. |
| SQ-10 | **Pirate Cat Docks: A Sling and a Prayer** | Recover the missing cargo sling and use the dock winch to lift the crew’s crate off the tide line. | The crate stays on the loading deck and the crew pays gold. This is the cargo-sling candidate above fleshed out, not a second quest or an early Part II unlock. |

**Build first:** SQ-01. One item, one handoff, one payout, and a visible change in the world. Follow it with SQ-02 to test a repeatable skill quest and SQ-03 to test a lasting world change.

**Before calling the first quest done:** Show the ask, item use, and reward before turn-in. Prototype these as shared adventure tasks: any of the five local seats can help; a single turn-in grants one payout to that adventure via its existing economy, never five payouts. Test two players interacting on the same frame, a fifth-seat delivery, quitting/reloading mid-quest and after turn-in, and a separate named save with no progress. Give players a way to recover a lost delivery item without duplicating it.
