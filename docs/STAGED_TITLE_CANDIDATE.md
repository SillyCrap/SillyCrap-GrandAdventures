# Staged title startup candidate — December 24

**Status: isolated candidate; NOT active on main.** Main startup behavior remains unchanged until the actual authored world, renderers, save flow and network flows pass full validation.

Repository branch: `dot/staged-title-startup-dec24`  
Exact candidate commit: `b3a732c96cd0ef81050c08bc62b76ab217dffd88`  
Candidate base: `2320a80cd9af2695ac7e296c529b9339d98a3b10`

The candidate creates the existing interactive title shell and settings/online services once, lets the existing real opening video finish or skip, then exposes its title while the same detached mountain builder proceeds. A single reservation queues the chosen New/Continue/Host/Join until actual world registration. No second world build or premature save/connection/seat join. Title-only Settings no longer pause the registering world; expensive material registry mutations from settings are deferred until the worker finishes. The real startup phase timestamps and actual build count are logged. It uses an explicit `--staged-title-startup` feature flag, default off, and never enables world terrain streaming by itself.

Validation: **40/40 native scoped checks** (22 real gate/worker/control checks, 18 exact changed Main/SaveGame hook checks against a surrogate shell and network/graphics dependencies). Candidate branch includes:
- `scripts/startup_title_gate.gd`
- Actual opt-in production Main, PauseMenu, SaveGame and NetCoop source changes.
- `tools/qa/staged_title_scope/run_scope.py`: reads exact candidate source, reconstructs the disposable fixture, runs both scopes.
- `tests/staged_title_startup_qa.gd`: full actual title-to-new-game acceptance test, not yet run because this restored cloud environment lacks the authored world checkout.
- `docs/staged_title_startup_qa.md`: implementation/limits and instructions.

On candidate branch:

```bash
python tools/qa/staged_title_scope/run_scope.py
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/staged_title_startup_qa.gd -- --staged-title-startup
```

Then real Windows/Steam Deck/Android graphical launches, settings controls, intro playback, cold/warm startup, actual host/join/continue, and route/terrain readiness in the **same** world. Registration remains synchronous in this candidate; full streaming is a separate opt-in workstream. Earlier unmerged title timing was ~6.65s, world build ~99s + ~15s registration, but these are **not current candidate measurements**. Do not infer an improvement in actual current authored-world load time from surrogate scope counts. No release and no default activation.
