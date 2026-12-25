# Staged title: native authored-world acceptance (default OFF)

The opt-in `--staged-title-startup` keeps one world build on a detached worker while the real title, controller lobby, Settings, Graphics, Online and named save picker are usable. The existing graphical Boot film still owns opening playback; headless QA intentionally does not play a movie. One selected local New/Load/Host or LAN Join reservation waits for actual registration. No second world is built. Normal shipping launch remains unchanged until graphical/device and final integrated validation.

## Actual authored project evidence

Base: exact recovered current source tree `2ce4088` (complete original authored assets, not a fixture), imported once in Godot 4.8. Two isolated native headless runs, each with fresh disposable `XDG_DATA_HOME` and full source/assets. First completed concurrently with a separate authored survey; second had the whole assembly slot exclusively. Both cold-cache runs created their own terrain cache. These numbers are elapsed on the test computer, not physical handset/Deck FPS or guarantees.

| Measurement | First full run | Corrected UI/audio full run |
|---|---:|---:|
| Boot scene change to interactive title | 16.242 s | 16.580 s |
| Main entry to title shell | 5.450 s | 5.380 s |
| Main entry to interactive title | 5.711 s | 5.622 s |
| Detached world build | 88.843 s | 87.772 s |
| Main-thread registration | 10.151 s | 8.690 s |
| Boot to two-seat playing state | 116.169 s | 113.639 s |
| Process wall / exit | 117.626 s / 0 | 115.261 s / 0 |
| Peak RSS | 3,336,028 KiB | 3,354,056 KiB |
| Detached wait-loop observed frame gaps | 12,621, p95 7.534 ms, max 89.101 ms | 12,559, p95 7.286 ms, max 150.407 ms |
| Authored acceptance | 19/19 | 21/21 (19 title + 2 real dock audio) |

Actual checks: two real simulated controller devices claim seats before world readiness; title Settings does not pause the builder; Graphics texture preference persists; Online panel opens, Join remains mode OFF and can be canceled; New Game reservation has no premature players; one Main and one actual mountain worker; both fresh seats physically wake inside Stiffles hut; surveyed home checkpoint matches; one named save exists. Zero GDScript errors in both runs. No opening chapter activation claimed: actual authority reported `authentic_story_cast_or_presentation_unavailable`. Optional daughter extension `--qa-daughter` was not exercised in these two runs.

Corrected exclusive run actual world phases: base1.697s; terrain7.021s; lower world50.881s; high mountain11.480s; mansion/docks/mine0.928s; Gloom/ferries7.661s; final details5.863s; world budget2.236s. Registration is still a real synchronous phase; this is responsive startup, not a claim that whole-world build or sustained frame time has become faster than a matched default-launch baseline. World streaming is separately gated.

## Native diagnosis and focused corrections

- First run: one stale deferred `grab_focus` diagnostic; two premature `/root/Sfx` lookups during detached dock/harbor construction; 660 `get_global_transform !is_inside_tree` diagnostics. Both full runs also emitted engine cleanup/resource/RID warnings at exit.
- Corrected run: weak-reference deferred focus checks validate the current page/control/tree; both dock builders attach sound once only after actual tree entry. Zero focus and zero premature root lookup errors. Actual CloudDock and CloudIslandHarbor had 4 and 7 audio nodes respectively including other existing emitters. Independent threaded real harbor scope verified its three original newly registered ambience loops, zero transform diagnostics.
- Temporary fine diagnostic markers (analysis only, not production changes) split all 660 remaining transform diagnostics into exactly 330 in Mount Gloom and 330 in remote scenery construction. Both instantiate Volcano. Their shared `gloom_storm_particles.gd` updraft `set_deferred("emitting",true)` triggered 11s × fixed30fps particle preprocess while still detached. Native exact legacy emitter reproduction emitted precisely 330 errors. The corrected production updraft defers activation until actual tree entry; both near/far variants preserve original particle count 112/48, 11s preprocess, 30fps, mesh/material and physical world origin. Scope 11/11 including legacy contrast, 0 patched transform errors. The full authored run after this final narrow fix is still pending; do not claim an error-free full startup yet.

## Reproduction

Run in an imported checkout with disposable data, keeping original assets:

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tests/staged_title_startup_qa.gd -- --staged-title-startup --startup-profile
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tests/volcano_updraft_tree_qa.gd
```

For exact legacy contrast, in a disposable checkout only, copy `git show 2ce4088:scripts/gloom_storm_particles.gd` to `tests/legacy_gloom_storm_particles.gd` and run the latter with `-- --compare-legacy`. The file is deliberately not shipped as a second production implementation.

Keep default OFF until a final full corrected authored run, graphical startup movie + title handoff, actual renderer/physical Windows/Deck/Android responsiveness, save loading and actual LAN validation. Do not publish a release from this candidate alone.
