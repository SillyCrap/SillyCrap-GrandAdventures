# Read-only baked cell survey — one actual full build, draft only

After an ordinary one-build Main finishes registering floors and checkpoints, call:

    var survey = preload("res://scripts/land/baked_stream_survey.gd")
    var requirements = survey.collect_world_requirements(main)
    var lower = preload("res://scripts/world/lower_slopes.gd")
    var lower_report = survey.survey(lower.baked(),main.level.terrain.get_node("LowerSlopes"),lower.FILE,requirements.required)
    survey.save_draft(lower_report,"user://lower-slopes.draft.res")

For the high mountain call with main.level.high.rock and its existing Land root, source "res://assets/land/high_mountain.res", same requirements. Only run if that actual ordinary full root exists. Attach the survey to the existing full run after world readiness; do not create a second full MountainLevel or startup penalty in normal play.

Source identity and actual ordinary Ground body shape count must match. Each compact baked near/plain mesh pair was appended by existing SKIN.show with corresponding actual concave shape index. This helper deterministically samples original near triangle centroids, casts short rays along each face normal (and vertical where suitable) against the actual world, records only hits whose collider is that original Ground and whose shape index equals the exact cell, plus face/position info. Missing probes are reported; no ground guessed. Stable generation derived from source SHA. Legacy compact bakes omit empty cells, IDs are ordinal + real bounds within exact source hash; new bake tooling should persist grid IDs.

Main-only collector uses original hut bunks, real checkpoint pads, current seats and cameras, actual passenger ferry saddles and landings/port approaches, mine hub existing route endpoints, original Valley and HighMountain authored trails, opening escort vectors, existing NPC routine endpoints. It interpolates existing route segments only. Physical requirements are accepted for a particular bake only by actual named Ground ray; unassigned other-provider/blocked/unsupported points are reported. Camera coordinates are kept separate as visual XZ interest, not certified ground. Explicit unresolved owners (complete cinematic/transport sweeps, alternate dimension returns, branch walks, missing checkpoint pads) remain pending.

Draft contains elapsed and max per-cell probe microseconds. Optional explicit export is restricted to user://...draft.res and forces BOTH native_route_certificate and admission_owner_verified false, even if caller changes report fields. It cannot write approved .stream.res files or game assets. If runtime high-mountain cuts changed geometry, report flags that separately: rebake/certification required. Real Main and device route admission remain outstanding.

Native scope **16/16** Godot 4.8 with exact survey, original BakedLand Ground and SKIN.show, saved synthetic cell bake; actual hit.shape indices 0,0,1,1,2,2 verified, real wrong collider above spawn rejected, detached/wrong-source/shape-count mismatches rejected, outside route and visual camera distinction, runtime cuts flagged, only uncertified draft export allowed. Main-only collector compiles and rejects unrelated fixture; actual Main collection, authored bakes and Deck/PC performance not run. No gameplay changes and no default enable.
