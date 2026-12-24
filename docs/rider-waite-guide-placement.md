# Rider–Waite dimensional guides

Owner explicitly authorized putting Doc and Marty in the mansion alongside the first floating Tarot card. This implementation registers the two **named guides only**, with their real author-supplied face/fidget scene variants. The separate Tarot collectible change owns the card and its per-seat state; no progression is changed here.

| Guide | Stable ID | Estate-local standing point | Height |
|---|---|---|---|
| Professor Chan the Temporal Molter (Doc) | professor_chan_temporal_molter | (-6, 0, -8) | 1.65m |
| Marty McFly the Temporal Drifter (Marty) | marty_mcfly_temporal_drifter | (6, 0, -8) | 1.55m |

Actual standing world positions (-30,159,-712) and (-18,159,-712); LowerCourt. The independent card location (0,0,-10) is clear and outside the guide paths. The named, stationary, nonblocking guides retain idle and fidget clips, turn toward approaching visitors, offer brief text about alternate-dimension beasts, and play the source-specific mouth gesture. Medusa retains Tarot activation. No synthetic voice, fabricated combat/capture mechanics, or quest reward. Registration appends after all existing residents so old network indices stay intact; repeat calls do not duplicate either name. Ambient/power-seeking/replacement/guitar behavior excludes these two essential guides. No unverified walk motion.

## Verified scope only
Godot native exact estate source generation, current mansion plan terrain grading, original rock kit and actual owner-made guide glTF variants, source Speech and stock StepUp. Source hero GLBs were fitted to native CharacterBody box probes using the real Pet sizing rules: Stiffles width .9m, height 1.7150956m; Larry width 1.1m, height 1.9019873m. Both successfully passed nine steps/waypoints from the foot of the grand stair, approached both guides, saw actual Speech revisions and mouth clip, then visited the card site and returned down the grand stairs. Distinct source identities, no duplicate, nonblocking layer, actual LowerCourt contact and head clearance verified. No jump or teleport on that estate route. The saved log is `tools/qa/rider_waite_guides/route.log.txt`.

Scope includes adapters for the unrelated Main/Folk/Pet/Npc/Terrain/TouchControls/material/lantern dependencies; terrain excludes other full-map grades. This is NOT a full Main or physical-device claim. Preview renders were taken in real estate geometry with scoped lighting; the scope lacks the full game's window_dusk shader global. Native production Npc/Folk integration, full public-road approach, co-op and complete lighting/device validation remain pending; use the assembled test `tests/rider_waite_guides_main_qa.gd` when the workspace is accessible. No release.

To rebuild the isolated scope: create a disposable Godot project from the .txt fixture files in tools/qa/rider_waite_guides (remove final .txt), use the original mansion plan, geometry, rider_waite_anomalies, rider_waite_boundary, closed_room, window_rooms, Speech, StepUp and their source shader/material dependencies and original rock kit / texture files from main; use actual Stiffles/Larry GLBs and exact external guide glTF buffers/texture from main. Use the matching adapters only inside that disposable project. Run Godot headless with --fixed-fps 60 --script mansion_guides_route_qa.gd; do not override these classes in the production project.
