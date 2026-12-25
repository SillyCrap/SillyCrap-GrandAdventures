# Staged title startup (candidate, default OFF)

Problem verified from exact source: current Main builds and registers the complete mountain, creates every campaign actor/dressing/quest/physics subsystem, then exposes the title. The decoder can overlap the build, but the player cannot use the title while waiting. On the former environment a previous unmerged candidate measured title shell approximately 6.65 seconds and one detached actual world worker ~99 seconds + ~15 seconds registration; that checkout was lost. Do not treat those numbers as measurements of this candidate.

Opt-in `--staged-title-startup` (disabled in normal shipping launch; incompatible with explicit `--no-thread`); **pending complete native authored-world and physical renderer QA**.

- Existing title theater, shared updater, save picker, settings, Online discovery and SillyPad seat handling created once before detached mountain builder. Real opening movie remains presented/skip-able; title becomes interactive when film ends, not when the world finishes.
- Main gameplay process stays disabled, campaign root 3D remains suspended, and no live actor/campfire/quest accesses until the actual detached mountain has registered. Title owns its own theater.
- One immutable pending New/Continue/Host/Join reservation. A selected New/Continue/Host cannot dispatch before registration. LAN Join mode stays OFF while pending, cancellation/back clears it; direct early host/join/start guards fail closed. No selected save is loaded and no seat joins before world registration. Staged settings do not pause the builder; texture/refraction preferences are persisted immediately but shared material-registry mutation is applied after the worker joins.
- Existing real movie cover remains hidden (not duplicated) during title-shell use so shader warmup can run on its own viewport after registration, then freed. No new loading movie/music. Title status reports actual phase without invented percentages. Main logs monotonic STARTUP_PROFILE milestones and build_count. There is exactly one mountain builder path, not a pretend progress bar.
- Default startup remains unchanged except harmless unavailable-state guards; no shipping flag is enabled. No release and no streaming default change.

## Reproducible validation
Native Godot 4.8 isolated scopes: 22/22 actual gate+Thread+Button, and 18/18 exact changed Main/SaveGame hunk execution using surrogate shell/network/cover/graphics classes. These prove the reservation, responsiveness and deferred-registry contracts, not real full mountain elapsed times or renderer safety.

Reproduce the native scopes from the candidate branch:
```
python tools/qa/staged_title_scope/run_scope.py
```

Run full authored-world acceptance when recovered:
```
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/staged_title_startup_qa.gd -- --staged-title-startup
```
The full test exercises actual title Settings/Graphics/Online, cancels queued join, queues two-seat fresh adventure, verifies one worker and actual hut/checkpoint/save. Also use same flag on Windows/Deck/Android graphical builds and inspect actual startup movie frames, title responsiveness, renderer warnings, settings, physical LAN, existing saved game and no extra startup loads.

Known limits: registration remains synchronous and may hitch; actual world creation not physically chunked by this change. Related terrain streaming work is independently gated. Previous detached world construction produced engine global-transform warnings in later phases; full exact source check remains essential before default activation.
