# Huli Jing — Monk highway connector follow-up

Source base main 3fda4a04f7aa964d315611263befc9522bb4981a. The earlier Huli Jing preparation identified an authentic Monk fringe pocket at X/Z (6,-485) and established two separate native walking intervals, but the complete public approach-to-forest connection remained unverified. Huli Jing remains the workbook owner's capture-beast row; the imported Phantom Blizzard Fox alias is still unconfirmed. Tarot #5 is independent.

## Reproduced defect and minimal world fix

An expanded native fixture mounted **42 original baked high-land cells, 4,805 native scatter records**, full actual Three Lantern City/Monk forest, original Lantern Pass and Gomez warming porch, Wind-Bell and Carl terraces, actual Cheeks camp static owner geometry, original mountain cairns and Strata guard artwork/collision. Existing old checkpoint pads and real source terrain were not substituted. The unrelated old Boots and Pants turnout brazier was attempted in an exploratory run and skipped by its existing native unfit-shoulder guard; the final selected route does not reach that turnout and does not modify it. No live townsfolk or encounter actors were added to the scope.

Before the fix the native collision-only graph connected the public fire to the fringe (215 points, 162.03 m), but genuine authored foliage triangles formed a visually blocked strip on the old highway at approximately x=-53…-48, z=-410…-401. Exact geometry tests found pine roots even centered **0.044 m and 0.101 m from the highway centerline** and bamboo/rocks across the same walking corridor. The old forest planting exclusion covered only the new city-path network, so a player could physically pass through these visible trees/props.

The new source-only shared planting check uses the existing scenic highway centerline, its authored 3.4 m half-width and conservative actual transformed source horizontal bounding radius plus .15 m. Only the forest planting that would overlap the public road is omitted. This makes no terrain, world-bake, mesh, skin, collision or asset edit. Native forest seeded candidate draws are unchanged; non-pine filtering happens after all original RNG draws, and pine detail slots are consumed just as before to preserve unrelated source/detail choices. Not a new tree-culling system or reduced model fidelity.

Native exact before/after audit:

| Group | Original | Retained | Omitted |
|---|---:|---:|---:|
| Pine components | 1,408 | 1,383 | 25 |
| Bamboo | 133 | 129 | 4 |
| Snowy shrubs | 131 | 131 | 0 |
| Stones | 74 | 72 | 2 |
| Total | 1,746 | 1,715 | 31 |

Only 31 original highway-overlap placements (1.78%) are omitted. All 1,715 surviving native source transforms, pine component identities/scales/rotations/detail assignments and nonpine art placements match the untouched-base records exactly. The test compares the complete sorted serialized retained-record SHA256 from the original native reference: 05ed628952ae6e539fe49b54627116d3e52c92c6267d981a8a55761444b39113. No surviving transform changes. Original nonpine replay in the developer-only Monk survey now applies the same exact source clearance and guards the updated grove and pine source hashes; it cannot approve capture or portal admission.

## Actual combined native route

The corrected native corridor search yields **281 points, 212.36 m** from the pre-existing LanternPassFire pad (MonkForestFire since Dec 30) to the nominated Monk fringe; it follows the original highway, existing northern city/forest trail and the clear final fringe. All 280 graph-edge midpoint vegetation/triangle slab-and-cylinder checks pass in addition to the graph vertex geometry/visual checks. No new path, map pointer, shortcut, checkpoint, handholding, or world geometry was added. The exact proposed fringe remains (6,81.63115,-485), static envelope radius 1.597817 m, relief .421204 m, and 33 native floor/shape samples. All original five public approach pads remain valid. Both actual playable Pets walk the entire route outbound and back continuously, in each tested quality profile, via normal native control inputs, without jump, teleport or respawn. These are complete native scoped walking retakes, not a stitched pair of fixture placements.

This closes the specific scoped physical walking connector gap; the game registry still does **not** designate a new local portal-return entitlement. The helper returns alias_confirmed=false, portal_ready=false, capture_ready=false and the public approach's return_ready=false. Alias approval, final dimensional entrance and combat arena/art design, live streamed Main, actual dynamic NPC/foliage and device-render retakes, native LAN capture authority, encounters and reward/state logic remain outside this change.

## Reproduce

Native Godot 4.8 headless, using disposable XDG data home and LIGHT_WORLD=0 (desktop-like) or LIGHT_WORLD=1 (mobile-like):

    godot --headless --path . --script res://tests/monk_connector_qa.gd --fixed-fps 60
    godot --headless --path . --script res://tests/monk_capture_site_survey_qa.gd --fixed-fps 60 -- --scan-grid

**Final exact-source retakes:** connector 17/17 mobile-like and 17/17 desktop-like, original survey regression 32/32 mobile-like and 32/32 desktop-like (98/98 checks total). All four processes exit 0 with no Godot errors, warnings or leaked instances. Both profiles independently reproduce the 212.36 m route, exact 1,715 survivor digest, 280 clear native midpoint samples and the two continuous actual hero roundtrips with no respawn.

The second command preserves the earlier physical-location regression including all 87 inner-grove native geometric candidates still blocked by original foliage. The highway repair does not turn the quiet grove itself into a capture arena. Headless native physics and original source-triangle checks are not rendering/hardware or full-world acceptance. No platform package or release built.
