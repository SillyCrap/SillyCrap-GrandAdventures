# Fengxi — Three Lantern City outer shoulder survey (preparation only)

**Follow-up:** the original southern candidate remains geometry-only and disconnected. A distinct eastern outer-city candidate now has a complete native walking roundtrip for both heroes without a world edit; see [Fengxi connector follow-up](FENGXI_THREE_LANTERN_CITY_CONNECTOR.md). Prefer the explicit east review helper for later encounter planning.

The owner's **GameSideQuests.xlsx** assigns Fengxi to **LanternCity**. The location registry has the direct source-name match for tusker_boar_demon_fengxi, native authentic rig/tusker_boar_demon_fengxi_rig.gltf, with the separate Jade Chrono Talisman capture device. The real owner is **Three Lantern City**, not lower Lantern Town or a home spawn. Tarot #19 shares the geographic city but is an unrelated creature and progression row; this survey never activates either roster.

## A clear static terrain pocket, not a playable entrance

The city's lower/east/south outskirts were surveyed with the original baked high mountain, real city buildings and native collision. A candidate at **X/Z (87,-293)**, **native floor (87,40.41939,-293)** on the southern shoulder has a genuine clear static model footprint. It is about 46 m horizontally south of the existing city fire, at the outer edge of the city plan, not inside the market lanes or courtyards. This is **geometry review only, NOT a recommended final live entrance** until a walkable public connection is established.

- Authentic detached native static AABB is **.976122 × 1.323910 × 1.902857 m** (origin -.491265,-.669088,-.951625). Exact source model SHA256 39ce7893083582a0256af652cda5f7e3d8318aed0fe00327ebd441bf065cfaed. A 1.75 m full-yaw clearance radius and additional headroom enclose the static source, not the eventual attack/jump/capture sweep.
- 33 resident floor/shape probes over the center and two rings returned .401829 m sampled relief. The existing street is 28.865 m away, old highway axis 20.903 m away, and original Pirate Docks access route 74.387 m away. No new floor, arena, path, vegetation removal, props or changes to the city's architecture.
- Native baked source assets/land/high_mountain.res SHA256 f4a529990cebd6ed3b344cffdfb0288acff387acc299ba16dd2caa18d1f14711. Final scoped fixtures mount 24 intersecting exact baked cells, 1,888 original scatter records using the normal Skin/Dress publication functions, actual Three Lantern City (64 lot blocks, 14 native connected compounds and 6 stairs), 2,796 individual native city meshes, and 48 original courtyard pines.
- The visual clearance probe uses the actual native mesh/scene transforms and the original baked Things transform records; it clips actual source triangles to the model's vertical slab and projected clearance cylinder. The deterministic courtyard-pine planting calculation is replayed exactly against the original city/plan source hashes and native instance count because Godot's headless dummy renderer provides no MultiMesh instance transforms. The survey fails closed if source coverage is missing: all original baked prop transforms within a conservative 24 m review neighborhood must be resident. Static city timber/furniture is additionally protected by source lot footprints, plazas, original street/lane and lift reservations; this is not an exhaustive visual test of animated/distant proxies, wind, or full-device rendering.
- Source protects actual settlement ranges, all public streets and old highway, existing lots, plazas, park, lifts, Monk forest, Cheeks training route/pad, Pirate Docks switchback and anchor, and nearby existing public pads (including cold authored coordinates). None was removed or relocated, and there is no new map pin or quest instruction.

Earlier exploratory 1 m scans found the narrow outer fringe nearly all unsuitable; a wider southern/eastern review found 71 clear static samples and rejected 78 other physically fitting samples that overlapped real visual triangles. This was exploration, not an exhaustive proof that a different finer sample or later corridor is impossible. A larger graph that included the original East Gate and old highway showed that the nominated southern pocket is disconnected from the public city-fire component under the current conservative constraints. An expanded reachable-only search with town, street, lot, lift, park, checkpoint, Cheeks and Pirate access exclusions still found no connected eligible clear geometry in its sampled scope. No location was forced into the city crowd or traffic.

## Existing public checkpoint and local access are independent; no complete route

The existing **ThreeLanternCityFire** (not a new checkpoint) has all five original native registered pads, each verified against floor normal, standing volume, body landing and adjacent footing:

- (88.5,50.00255,-338.55)
- (85.5,49.9998,-338.55)
- (85.5,49.9998,-337.02)
- (87.0,49.9998,-337.02)
- (88.5,50.00255,-337.02)

Both real Pets, Stiffles and Larry, were separately started on the existing third pad and walked to the original East Gate street and back along the actual native graph (86 points, about 63.75 m horizontal, no jump/control shortcut, no removed collision or speed override). In a separate disposable QA start from the native clear point near (93,41.18711,-294), each walked on the isolated shoulder to (87,40.42148,-293.25) and back (10 graph points, about 6.75 m). That second start is a test-only placement on existing terrain, **not a new public checkpoint or in-game teleport**.

**The complete connection from ThreeLanternCityFire to the proposed southern shoulder is not certified.** The graph tests spanning the actual existing city and adjacent highway cannot connect these two independently walkable intervals. This is not evidence that no route could exist in the complete live world; it is a specific remaining admission/planning issue. Prefer finding or authoring an appropriate real path outside settled streets, or selecting a different eligible site, before any portal or capture is enrolled. The helper returns placement_ready=true for verified static geometry only, public_approach.approach_ready=true for the genuine public pads separately, and deliberately return_ready=false, portal_ready=false, capture_ready=false always. The existing checkpoint registration and Tarot chain are unchanged.

## Scope

Base source main c78c3f9b43fc36d9243765a16ad35741e33e4500. Three new independent source, QA and documentation files only; no original source content, model, terrain, scene, scripts, imports, quest/capture state or rewards edited. Development-only read-only helper; do not run it per frame or use it as gameplay admission. Full assembled/streamed world, actual NPC traffic and schedule, attack/capture collision sweep, physical authored connector, real device visuals and LAN capture authority are not verified. No release or activation.

Native test command (disposable XDG data home; LIGHT_WORLD=1 mobile-like, LIGHT_WORLD=0 desktop-like):

    godot --headless --path . --script res://tests/lanterncity_capture_site_survey_qa.gd --fixed-fps 60

**Exact final source: 31/31 mobile-like and 31/31 desktop-like (62/62)**, both exit 0, no warnings, errors or leaks. The final graphs contain 17,174 and 17,034 native graph points respectively after profile-specific visual clearance; both reproduce the same 86-point public East Gate walking route, 10-point isolated shoulder route, five public pads, 33-sample nominated static floor and neutral game state. Missing source and cold scatter membership fail closed. One earlier exploratory desktop shutdown had resource diagnostics after all 30 assertions passed; the final fixture explicitly releases visual/graph caches and waits native teardown, resolving them without altering terrain or gameplay.

