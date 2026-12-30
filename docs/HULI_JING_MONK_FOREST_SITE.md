# Huli Jing — Monk forest approach survey (preparation only)

**Later connector follow-up:** see [Huli Jing — Monk highway connector](HULI_JING_MONK_CONNECTOR.md) for the source-only highway vegetation clearance and continuous native walking evidence. The historical pre-fix counts and partial route limitation below describe the original preparation milestone. No portal, capture enrollment, model alias confirmation or Tarot activation resulted from the later work.

The owner's **GameSideQuests.xlsx** lists Huli Jing at **Monk**. The exact registry separately maps that row to candidate imported phantom_blizzard_fox and identifies the actual Three Lantern City/StifflesMonkForest owner, not Frostbite Monastery, the old Goat Shrine or Tarot #5. **The Huli Jing ↔ Phantom Blizzard Fox alias remains unconfirmed**, and no capture is enrolled. Tarot #5 has its own different owner creature/chain despite the shared general region.

## Physical finding

The planted forest is busy and beautiful: 1,408 exact seated native pine root records and 338 non-pine placements (133 bamboo, 131 snowy shrubs, 74 rocks), plus native baked-land scatter. A 1 m sample grid inside the authored forest bounds found **87 physically fitting sample pockets and all 87 intersect genuine source vegetation triangles**. This is a measured grid result, not a claim against every possible sub-metre spot. Do not flatten, remove or disguise these existing trees, path spurs, meditation area, shrine or Cedar Rest just to force an encounter.

The review pocket we verified is the **immediate northeastern forest fringe, X/Z (6,-485)**. It is 8 m east of the authored forest rectangle, in its 10 m surrounding neighborhood, not an in-grove clearing. Actual baked collision floor = **(6,81.63115,-485)**. It is 14.798 m from the authored forest path; outside current safe town, path, shrine/rest/fortress and nearby public checkpoint exclusion margins. This is only a geometry/approach proposal at the owner's Monk region; no claimed final arena or exact portal placement.

- Native detached authentic candidate GLTF static AABB is **1.640947 × 1.901047 × 1.457026 m**, origin (-.819735,-.951043,-.728569). Source SHA256 e75fb19ef3e5ae1a9fd0dc4938dad0ad0c908a5cd6a97d0e2ace03a20b31024f. The 1.597817 m full-yaw clearance radius includes an additional .5 m. This certifies static geometry only, not an animated jump/attack/capture sweep.
- 33 actual resident floor/shape probes over the full center and two rings; sampled relief .421204 m. Whole overhead cylinder and individual standing columns cleared. Original baked MountainRock resource SHA256 f4a529990cebd6ed3b344cffdfb0288acff387acc299ba16dd2caa18d1f14711; no terrain edit.
- Physical visual clearance uses original native pine root transforms and source component meshes, including native detailed mesh when present, and the actual baked Things placements. Non-pine shapes replay the exact authored seeded forest scatter routine because Godot's headless dummy renderer does not return the original MultiMesh transforms; all native per-kind counts must match, and the exact grove and pine-component source hashes must match. Broad transformed AABB filter is narrowed by clipping actual mesh triangles to the model envelope's vertical slab and testing the projected cylinder; not just a blanket pine canopy guess.
- Native real level/owner identity/registered city arrival, real high ground, no fake or cold owners, source mismatch, missing model, missing/empty visual data or unauthorized identity. Cold authored checkpoint sites still have exclusion areas. Calls never warm sections or edit the game state. The helper is a development-source survey only, not a per-frame scanner or an exported-game admission system. The inspect_prepared entrypoint recalculates X/Z's current native Y and envelope rather than creating a spawn.

## Existing public approach is NOT a new local portal return

Original **LanternPassFire** (since Dec 30 it's called **MonkForestFire**: Lantern Pass has moved up, the fire has stayed) has five native registered pads:
- (-78.825,69.99969,-410.8871)
- (-81.92399,69.99969,-410.7881)
- (-81.825,69.99969,-409.3571)
- (-80.325,69.99969,-409.3571)
- (-78.825,69.99969,-409.3571)

These native pad/standing/body-drop/edge checks pass. Two independently scoped continuous walking routes passed with both original Pets, Stiffles and Larry: from original registered fire to the old highway at (-55,67,-405) and back; from the exact existing forest-loop control point near (-9,79,-481) to the surveyed fringe and back (47 native graph points, ~34.5 m horizontal, native endpoints within .25 m). Each independent QA run starts the actual hero at its existing authored start, then walks the interval without jumping, teleport/speed override or removed collision.

**The complete route connecting the public highway and the forest loop is not certified.** The conservative collision/vegetation graph did not connect those two segments in this scoped world, even when an earlier exploratory fixture was expanded east and south. This is not evidence that the complete live world is impassable; it is a remaining route-admission test, possibly through the full city approach. No fabricated portal-return coordinate, alternate checkpoint entitlement or invisible shortcut. The executable registry's Monk row remains without a local portal return, and the helper deliberately returns return_ready=false while approach_ready=true if the existing public pads are valid. Both portal_ready and capture_ready always remain false, as does alias_confirmed.

## Exact scope and retakes

Source base main 13e351e98062eaa4c968667e287383ead44239c5. Only the independent new helper, this note and a QA source are added. Native Godot 4.8 tests instantiate 16 intersecting untouched baked high-land cells using the actual Skin and Dress publication functions (1,834 native original scatter records), native full Three Lantern City/Monk forest, original Lantern Pass market builder and Wind-Bell Fortress; the forest and nearby roads are the actual authored content, not a mock floor. No world asset, original rig, scene, .godot or import file was manually edited. Source files under test and native model/land bytes are unchanged. No ordinary NPC, portal, boss, device, reward, card, capture, quest, wallet or checkpoint is created or altered by the survey.

Run with disposable XDG data home and LIGHT_WORLD=1 (mobile-like) or LIGHT_WORLD=0 (desktop-like):
    
    godot --headless --path . --script res://tests/monk_capture_site_survey_qa.gd --fixed-fps 60 -- --scan-grid

**Final exact-source native retakes: 32/32 mobile-like and 32/32 desktop-like (64/64)**, both exit 0 with no Godot warnings/errors/leaks. Each independently reproduces the 87/87 inside-grove visual rejections, the same fringe floor and clearance, same five existing public pads, both native walking intervals by each hero, and zero survey-side state changes. Earlier longer development retakes passed all assertions but emitted shutdown diagnostics; the final fixture explicitly releases scan/cache/route references and waits native teardown, resolving those diagnostics without gameplay code changes.

Full assembled/streamed Main, real NPC movement, actual device rendering, moving foliage/grass, avatar camera/visual preview, native LAN capture authority, boss and attack sweep, final encounter entrance/area and confirm authentic Huli Jing alias remain separate unanswered gates. Neither profile constitutes hardware acceptance. No new build or release.
