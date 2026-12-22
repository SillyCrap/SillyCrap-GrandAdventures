# Working on Grand Adventures

- Start with the [shared running checklist](docs/WORK_CHECKLIST.md) on `main`. Read the latest version even when working on an older feature branch. Check the linked PRs before touching overlapping files.
- Claim or update the relevant checklist ID before starting. Use that same item to leave your branch, a concise handoff, and test evidence. If another worker is active on it, coordinate before changing the same files.
- For all agents, `main` is the shared destination for tested, authorized fixes. Push each fix as it is ready. Sync first and use a fast-forward update. If `main` moves, reconcile the changes and recheck affected behavior before pushing. Never force-push over another worker.
- Verify the commit and changed files on remote `main`, then post its link and test results on the checklist item. If a push is blocked, say which revision is still local or on a branch.
- Keep isolated prototypes, integrated fixes, and verification on a physical device distinct. Don't close an item based on source inspection or screenshots alone when it requires a live test.
- This file doesn't grant permission to merge features, publish builds, or write over someone else's work.
- Need a building, street, dock or anything to furnish one? Use the [building maker](scripts/buildings/README.md) instead of modelling it by hand: `BuildingMaker.put(level, at, yaw)` makes one that suits the spot. Add parts to it rather than around it.
- Need a mountain, valley, river, road, bridge or cave, or trees and rocks on one? Use the [land maker](scripts/land/README.md): `LandMaker.make({"form": "pillars", "seed": 3, "place": "snowfield", "with": [{"add": "river"}]})`. It shapes the ground to suit, dresses it and makes it react. Aim for China's snow mountains. Add features to it rather than around it.
- Need smoke? `SmokePlume.new().build(at, "chimney")` ([smoke_plume.gd](scripts/props/smoke_plume.gd)): signal, chimney, campfire, incense, kiln, exhale, or add a kind. It's simulated: wind, ceilings, passers-by and dolphins all move it. `SmokePlume.disturb(at, push)` shoves whatever's there.
