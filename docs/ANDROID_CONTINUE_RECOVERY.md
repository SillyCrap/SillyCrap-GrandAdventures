# Android Continue recovery — Dec 27, 2026

Owner reported v0.5.6 Android **Load Game closes the app**, while **New Game works**. No device log or physical Android test is available for this incident; do not call a native memory/driver crash confirmed or claim device acceptance.

## Exact source divergence

The published source `89a8d513a334d85698b6db586ca90ee9747b8240` and current base `b80376316a43712bfbcfbac8df368a82cf7b1e5d` have the same `scripts/world/spawn_region_interest.gd` Git blob `92159304654fcd4c98e830b7a98ed63a6c1b8238`. The production staged builder admits construction interest for a fresh offline adventure or a certified partial-stream decision, but ordinary/noncertified Continue returned an empty interest. That meant the existing optional authored harbor, dock, farm and city regions all assembled eagerly on ordinary Android Continue, whereas New uses the cold-region path. This is a concrete avoidable load-only allocation difference; it is not proof of the phone's exact termination cause.

## Recovery policy

Only the ordinary **mobile offline Continue** with an explicit selected save/valid input roster uses the new read-only interest. It uses exactly the same selected-record reader and checkpoint migration as existing save arrival code. All five saved numbered seat centers are included, even players not currently connected; the original solo companion destination is included. Existing region constructors decide which distant optional regions can remain cold. No terrain streaming certificate is manufactured; no save, checkpoint, wallet, story, map, or physics coordinates are changed. Certified stream policy, ordinary desktop, host/guest and New remain unchanged.

The selected file SHA and active slot must still match just before save restore, and every original/migrated checkpoint center in the interest must have a genuine registered five-pad native checkpoint array after the real assembled-world survey. Missing survey or changed bytes do not place actors or reset an adventure. Return to the title with an explicit retry notice; for a missing survey only, the exact unchanged selected slot+digest can retry via the pre-existing complete-world path, preserving unrelated slots' new behavior. A complete-world fallback may still exceed the device memory budget; it is not a certified recovery promise. Additional Android startup breadcrumbs distinguish save restoration from player placement/first gameplay frames.

## Verification / limitations

- Scoped Godot 4.8 test `tests/android_continue_interest_qa.gd`: 32/32 passed, exact unchanged Game/SaveGame/SaveArrivalPreview and Cheeks migration scripts, with unrelated game dependencies stubbed. Real temporary named/legacy JSON creation and file digests, selected slot checks, future reconnect seat centers, exact Game registry and restore semantics, stale file rejection, invalid coordinate/roster/path, per-slot retry, existing certified-stream selection. Fixture pads are synthetic arrays passed to the authentic Game registry, not native terrain surveys.
- `tests/android_continue_actual_main_qa.gd`: syntax checked in Godot 4.8; actual full world execution pending. The complete checkout was unavailable after cloud reset. Its writer uses the actual New named UI and real assembled kettle IDs/pads; separate reader processes use the actual Load Game picker, home vs three far recovery seats, and compare unchanged selected file hashes and recorded physical pads after Continue. Run with one dedicated temporary XDG_DATA_HOME as described at its top.
- No physical Android, signed/rebuilt APK, package certificate changes, or release. The real assembled-world regression and physical Android re-test remain mandatory before calling the issue fixed.
