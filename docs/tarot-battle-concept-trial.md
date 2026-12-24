# CONCEPT ONLY — Tarot boss combat state trial

Owner gave attack names through the actual cards, but the rules, tuning, timing, damage and arena interactions in this trial **are not approved canon or live gameplay**. No location placement, world geometry, real Medusa changes, launchable boss encounter, damage adapter, character unlock, currency, release, or Honey Pot quantity is implemented.

| Boss | Proposed distinct behavior | Proposed counterplay |
| --- | --- | --- |
| #1 Moldfang, Spore-Rot Alchemist | Toxic Brew marks a fixed patch during windup, then leaves a persistent poisonous pool; Caustic Fumigation is a distinct nearby cloud. | Read telegraphs; move off the mark and out of the cloud, observe recovery. |
| #2 Serpent Queen, Venom-Coil Medusa | Venomous Gaze checks proximity, line of sight, facing; Toxic Serpent Strike is an aimed lunge whose direction is frozen at warning time. | Turn or break line of sight, dodge laterally from the lunge. |

The isolated combat core returns telegraph, resolve, pool and requested hit events to a future actual arena adapter. It does not apply player damage, grant inventory or create a level. The guarded encounter adapter verifies local controlled seat against the actual `Game.wallet_owner` API and existing per-seat `tarot_progression`. Wrong source, invalid local owner, stale/reloaded fight, invalid collision damage, premature or repeated seal, and wrong seat do not grant a card. #2 cannot start a real chain trial until a verified entrance ID is added by the authorized world integration. No invented #16. A monotonic ephemeral generation token guards the same-seat/card fight against callbacks from old arenas; it is never persisted. No change in save format or existing owner inventory.

The caller must be an actual verified local collision/physics adapter when integrated, not generic player input, UI, arbitrary remote calls or untrusted observations. Network synchronization is intentionally not authorized by this scope. A zero-health real collision must first mark an existing chain encounter defeated; only an explicit separate seal calls the original authorized progression transaction. Reward entitlement remains exactly one per sealed boss, not actual pot credit. Both bosses remain authentic, distinct native assets with preview motions only.

Native scoped QA: `bash tools/qa/tarot_state_scope/run.sh`. Prior 70/70 ownership/save/cheat tests unchanged, additional concept/adapter 60/60. Covers separate patterns and counterplay, invalid observations/delta/hits, per-seat isolation, zero HP vs nonlethal, separate defeat/seal, reset/reload stale callback and abandon protection, same-seat new generation, no actual pot amount. No full-world or LAN claim.

## Actual Main roster interface compatibility follow-up

This still-dormant adapter must use `Main.player(slot)` returning an actual Player wrapper, with `pet`, `slot`, `remote`, and `leaving`; never assume it returns a Pet directly. Revised guards check playing state, local wrapper and actual controlled Pet identity at begin, every collision and seal. Remote/leaving/title denied; if the roster pet changes mid-fight, stale body cannot defeat or seal and new owner must start a fresh encounter. The fixture now mirrors that real shape with CharacterBody/Pet typed body. Native updated **69/69** concept/authority and **70/70** prior ownership/save/cheat regression. No live arena, portal, activation, reward-credit, or world placement in this compatibility patch. Concept combat remains concept-only.
