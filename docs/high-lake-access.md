# Great Wall high lake: access and recovery QA

## Public routes and safe recovery

- From the Great Wall crossing, take the northern gate/market landing, then turn down the rocky trail that reverses direction twice. It reaches a dry shelf on the northwest side of High Lake. Follow the same switchbacks back to the bridge; there is no jump or portal required.
- The public eastern woodland approach branches west along a separate shore trail to the snowman play area. Do not jump off the raised bridge or cliff: the game retains its usual fatal-impact recovery. The lake's water surface is reactive art/gameplay contact, not a newly implemented swim route.
- The two public shoreline checkpoint braziers are placed off the walking tread. They use the existing campfire's passive seat-local save volume and the engine's surveyed five-player pads; they do not move a walker when touched. Their seats are above the lake, offset from the solid bowl. The hidden cottage remains unmarked and its route unchanged.

## Baseline actual Main

Current recovered assembled source, native Godot 4.8, actual Stiffles/P1 and Larry/P2 with production Pet physics. Staged each at a public approach then walked continuously there and back without jumping, forced only normal movement; no debug relocation between outbound and return legs. Both heroes traversed bridge→two-switchback north descent→dry northwest bank→bridge, and separately eastern approach→shore/fort entrance→eastern approach. 16/16 checks, zero respawned signals and no transfer. The absence of local checkpoint made recovery at an older distant marker possible if someone actually fell.

## Added checkpoint placement

The physical 4m heightfield was first surveyed with the production _seat_pads function. Northwest site GreatWallLakeshoreFire is at approximately (-22.57,154.05,-861.08), with its five pads on the adjacent trail side, dry floor minimum 153.91 m. Eastern site GreatWallPlayShoreFire is approximately (95.02,153.73,-789.74), five pads dry floor minimum 153.98m. Lake surface is 152.20m. Both pad sets use a rotated five-seat layout, minimum 3.48m from their bowl. No change to land, falls, water, hidden home, cart tunnel, or existing checkpoint identifiers.

## Live checkpoint regression

Actual Main with both installed fires passed all ten physical pad checks. The short local route regression walked both heroes through each fire's contact region (four independent checkpoint changes), left the other seat's checkpoint untouched, and invoked one intentional recovery at each fire for each hero. All four landed on their own dry, grounded pad and walked away. The test recorded exactly two intentional respawn signals per hero, and no spontaneous respawn.

The first checkpoint run had one test-only false stall: a vertical floor probe at Larry's stationary northwest return start selected his own head at y=154.963 rather than the physical shore under his grounded feet at y=153.56. The normal collision layers were retained so checkpoint Area3D contact is real. The QA floor probes now explicitly exclude the Pet RIDs while preserving ordinary actor physics. The earlier full no-jump Larry roundtrip passed, and the checkpoint run's recovery and onward walk also passed. The 39/40 checkpoint-run log documents this harness issue.
