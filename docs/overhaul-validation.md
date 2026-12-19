# Mountain overhaul validation

Scope: PR #71, with the updated gameplay tests at `0e665dfde4995207fa68cb12c0069ae84c6a32c3` and the Bee Cave entrance art at `2176a9efbe31757f82182987b255da83bcff5194`. The desktop QA project runs the changed source against Preview 23 imported assets; it is not a fresh checkout or an Android, multi-device LAN, or performance pass.

- Eight focused map checks passed, including the Jade Valley lower street, Honey Bog, the summit ferry, and Bee Cave. Both local players also independently walked Jade Mine Line 3 through to Mount Gloom; route hints and camera range reset correctly.
- Localhost co-op passed host/guest joining, movement and replication. Five-player local joining/layout and per-player pause passed. No routed LAN or five-device test.
- The solo follower test now checks that Larry does not teleport immediately and does eventually rejoin; its targeted run passed.
- Before the fixture updates, the long local run reached 126 passing cases, six failing cases, and timed out with three cases left. The last three passed separately. The six failures were reproduced and the revised checks passed in targeted runs: authored gloves, painted color grade, controller navigation through Journal/Wanted, the Bear's attack wind-up, Alf's cat chase and reversible plant damage, and Porter Tam's lower Cloud Dock apron. These are test updates, not gameplay changes. A new uninterrupted run was started; do not read the combined evidence as a clean full-suite run.
- The Bee Cave entrance now has broken rock ledges and quieter amber details. The path from West Pass into Bee Cave and the Queen's court checks passed with the revised art. No collision or interior change.
- Two representative assets (pines and rocks) imported successfully from an empty Godot cache and used their shared canonical texture. The complete project asset import remains unverified. GitHub Actions run `50518136200` reported failure but returned no job steps, so the cause is not established. Keep the PR unmerged until the relevant checks pass.

## Corner-follow check and cleft recheck

- The uninterrupted desktop run finished 134/135. The only failing assertion was Larry's old 4.5 m cutoff after a corner. Replays with three fixed seeds tracked both straight and turned legs: Larry walked over 6.6 m along the turn, remained on the floor, used zero rescues, and stopped 3.68–4.67 m away. The solo rejoin radius is 5.25 m.
- The revised test checks progress in each direction, the final gap on both legs (2.25–5.5 m), and no catch-up or airborne finish during ordinary following. The revised case passed. A negative control holding Larry in place during the turn failed both movement and distance checks (11.30 m). Delayed recovery and control swap remain tested; no gameplay parameters changed.
- The later asymmetric cleft at `57ebdbdce64d04de3a872dd7b97fafa7d3a0fec4` separately passed walk-in and walk-out probes with both characters and the West Pass/Bee Cave and Queen's court checks. The new complete replay includes that geometry. A full clean import remains unverified; GitHub Actions run `50518617929` failed without job steps and its log is unavailable. Do not merge on the desktop overlay alone.

## Recessed Bee Cave and outside Honey Bog mist

- The entrance sleeve now begins 2.25 m behind the original ramp start. The ramp and existing Queen route remain in place. Fractured rock continues into the lit inner lip; a new film joins the existing honey feeder. The eight scarp groves no longer use the modeled snow platforms, and all 32 sampled trunk tips meet rendered terrain.
- Queen's court, the West Pass through route, and Honey Bog boardwalk/stickiness tests passed together in the desktop imported-asset review scene. Eight feathered exterior banks follow basin footprints; sightlines from four outside points saw two to eight banks while the vapor-zone weight was 0. An inlet gap leaves the cave runoff visible.
- Real scoped Compatibility gameplay previews of the cave and the dry approach were captured at reduced settings. These are not Android, performance, clean import, or matched quality tests. The overall merge gate remains open: the prior desktop suite failed the honey-theft case and aborted assertions in the cast-menu and wardrobe cases despite reporting them as passed. The GitHub workflow reported failure without job steps.

## Regression follow-up

- The last uninterrupted review overlay passed Larry's revised turn check, failed player honey theft at the old assertion, and aborted wardrobe and cast-menu assertions with script errors even though the runner logged those cases as passing. This was not a clean run.
- The player-theft failure was reproduced with seed 777: Stiffles inadvertently picked up the earlier recovery drop, then the cat correctly stole one but the inventory assertion saw the wrong starting total. A different seed showed the first chef's intentional retaliation after being headbutted could also interfere with a new theft immediately afterward. The revised fixture exercises the ordinary target picker using the second chef, after verifying and clearing the first encounter; four seeded tests passed without modifying cat gameplay.
- The wardrobe and casting cases passed through their actual entry points: imported chick and Cheeks materials stay at their original look, rat-kid clothes vary, townsfolk still converse, and the second player's Multiplayer menu actually brings the view back from a simulated bridge. No physical bridge device was tested.
- A new full local replay integrates those fixes and the latest cave/bog pass. The earlier run used imported Preview 23 assets, as does this replay. Keep clean source import and Actions as separate gates.
