# Restore three missing upper-route checkpoints

The real upper-route checkpoint installer skipped three named sites because the old floor or the old five-seat layout did not pass its physical safety checks. This patch preserves their site/node identifiers and changes only checkpoint placements and narrowly scoped save alias registration.

| Existing checkpoint | New location | Reason |
|---|---|---|
| FrostbiteTrailFire / monastery | (-76.50,146.94,-741.00), alongside the signed mine spur at the south foot of Frostbite mountain | The old fire at (-73.50,148,-758.90) is now about 40.7m below the physical surface. The new fire is roughly 18.1m away horizontally and 3.4m off the actual signed trail. |
| BrassworksYardFire / brassworks | (-169.72,172.84,-891.89), freight apron near the north guard | Original floor survives but default spawn pads encroach on the freight worksite. The new bowl is around 1.68m from its former position, with five rotated pads in the surveyed dry aisle. |
| CliffworksDryDeckFire / cliffworks | (-194.80,193.89,-780.75), outer end of the revised lower railway platform | Today's lower track/deck has been fitted at a higher elevation; the former 159.81m location is over 30m beneath the physical deck. New bowl is off the active rail centerline and its side-facing pads are on the outer deck. |

## Compatibility and tests

The Game helper recognizes only these three restored legacy checkpoint IDs, with fixed original serialized centers and bounded horizontal moves (25m monastery, 7m freight and railway). It reads pads only from the newly registered physical checkpoint, which has already passed the existing five-seat finite/local registration and terrain/standing/full-body safety survey. It installs a decimeter key alias for the old center instead of changing the stored checkpoint value or another seat. A rejected or unregistered site cannot establish an alias.

The QA builds production carved high terrain, the Frostbite structures, freight wharf and actual Cliffworks deck and parked cart, then uses the production checkpoint installer and both Pet heroes. It exercises normal walking touch on the existing local public paths, seat-local save changes, ordinary return walking, explicit recovery at the current checkpoint, and explicit recovery starting from the old serialized center. No scene landforms, cart alignment, gates, or new teleport routes are changed.

## Follow-up area repairs

- Frostbite's original monastery forecourt was authored at y=148m but current Great Wall market-side mountain grade envelops the old site. Audit actual monastery architecture/ground contact and reconstruct or relocate the authored monastery to a genuine accessible plateau. Preserve the signed mine spur, Great Wall and wet tunnel, rail and Rider–Waite road.
- Freight apron exploration in the scoped test reproduced a terrain obstruction farther toward the old workshop (around wharf local x=-17.2,z=34.95). Check the full production route beyond this restored checkpoint before claiming workshop access is repaired. The checkpoint correction does not introduce or remove the obstruction.

## Scoped results

Native Godot 4.8 scope exited 0 with 85/85 checks. Both real heroes walked the three changed checkpoint areas continuously in both directions, without inadvertent respawn; all six touches updated only their own seat. All six current-coordinate and six legacy-coordinate intentional recoveries were grounded at their assigned pads, and each current pad allowed walking away. The restored Cliffworks bowl lies 3.905m from the real wagon track center, and the minimum of its five pad distances is 2.397m (wagon body width 1.80m). Unknown-site and out-of-range alias attempts were rejected.

## Actual assembled Main results

The full native Main regression also exited 0: 85/85. No Frostbite, Brassworks, or Cliffworks install skip or alias rejection warnings. Both selected local heroes passed the same real-world public path roundtrips, independently activated all three checkpoints, and recovered onto their own dry assigned pads from both the new saved center and the old legacy center. Zero spontaneous respawns. This is native CPU/headless gameplay QA, not a physical controller/device performance test.
