# Xianhe — owner-confirmed High Lake Great Bridge / native approach review

The owner-authored GameSideQuests.xlsx assigns **Xianhe → Bridge**. This is the separate capture roster's authentic **Shadow-Wing Crane Xianhe**, not Tarot #23 (Shadow-Ferry Dolphin), not a normal dolphin or Walter, and not a Chinese Peril. Tarot #17 uses the distinct text “The Lake By The Bridge (Bridge)”, but neither that card nor the adjacent workbook row unlocks or confirms Xianhe's capture encounter.

## Dec 29 owner confirmation

The owner has now explicitly confirmed Xianhe at the **big three-arch High Lake stone bridge with the market shops, waterfall and railway underneath**. This exactly identifies the actual source `HighLakeAdventure/LakeInletBridge` (40 m masonry span, three arches, market and underlying rail), not the old rope crossing, Monk bridge, Spires bridge or a speculative lake. The earlier candidate comparison below is historical. The specific private tear and ordinary safe return still require genuine physical verification; do not obstruct the normal bridge deck, shop/market traffic, waterfalls, rail or public checkpoint. No Tarot identity or encounter, registry return, checkpoint, live reward, public capture activation or platform release follows from site confirmation alone.

## Compare the actual named crossings

The previously committed [location register](ALTERNATE_DIMENSION_LOCATION_PREPARATION.md) nominates the existing **HighLakeAdventure/LakeInletBridge** as the leading source match, but deliberately leaves the return/checkpoint empty. The site is now confirmed as stated above; the empty return/checkpoint and non-active status remain until genuine native integration proof.

| Candidate | Supporting source | Why it is not automatically the owner's intended site |
|---|---|---|
| High Lake grand stone crossing / market | `scripts/high_lake_adventure.gd` builds `LakeInletBridge` from `scripts/props/high_lake_stone_crossing.gd`, over the real flowing lake feeder, with three open masonry arches, 40 m span, shop rows and a rail crossing below. [Owner notes](owner-notes.md) describe this bridge/lake, its market, falls and return trail. | Best existing named source candidate for the intended bridge and lake description, but not a confirmed Xianhe landing. The lake and its descending footpath are only a public approach. |
| Earlier Great Bridge plan between Ice Canyon and Three Lantern City | [WORLD_ROUTE.md](WORLD_ROUTE.md) and `docs/refs/world_route.jpg` put planned route stop #6 near (40,-265), distinct from the separate High Lake side-trip marker. | The planned map is not the current built coordinates and the workbook supplies no coordinate or screenshot tie. Do not silently treat the schematic and the actual high crossing as the same physical site. |
| Original lower chasm crossing | `scripts/level.gd` builds the original `RopeBridge` across the chasm with the SouthBankSurveyFire and NorthBankSurveyFire nearby. | A real playable bridge on the early route, but no evidence uniquely connects Xianhe to it. Its narrow deck and checkpoint lanes must stay open. |
| Spires gorge bridges | `scripts/high_mountain.gd` builds the original rope bridges; `scripts/visual/spires_covered_east_bridge.gd` adds the separately signed East Covered Bridge. | Named crossings on a later route, not the High Lake grand stone span or early chasm; no source ties Xianhe specifically to these. |
| Monk Forest bridge and Golden Honey Chasm | Monk's concept includes its own quiet arched stream crossing; `scripts/golden_chasm_room.gd` has a separate trestle across the mine drop. | Monk is already the owner's independent Huli Jing site; Golden Honey Chasm is a separate mine route with no Xianhe-specific assignment. |

The owner concept panorama `docs/refs/world_map.jpg` also visibly contains multiple bridges: lake/city, lower valley, rope crossing and dock-side spans. The artwork does not disambiguate a cell stating only "Bridge". This historical comparison preceded the owner’s explicit Dec 29 confirmation of the High Lake stone bridge.

## Scoped native preparation of High Lake public approach

- Exact actual model imported and measured detached (never enrolled into the scene): native envelope position (-0.935475,-0.943169,-0.609785), size (1.886971,1.883230,1.217167) model units. Existing [Xianhe motion QA](capture-beast-xianhe-motion.md) has an independent suspended wingbeat/neck scan, no regular ground locomotion. A future landing/flight encounter needs a vetted swept clearance including actual scale, moving feathers, players and attacks. Static model dimensions are not an arena radius or proof of flight clearance.
- Scoped native fixture mounts 20 real baked high mountain cells, production carved-mouth collision, 1,581 actual scatter instances, full HighLakeAdventure assembly, its own stone crossing, markets, snow, falls, lake, shoreline/descent and the actual undercrossing railway builder. No substitute collision or invented geometry.
- Existing `GreatWallLakeshoreFire` has five original registered separate pads; all five have dry native ground (above lake Y+0.55 m), walkable normals (>0.81). This fire is an existing public checkpoint and does not become Xianhe's return.
- Both real controllable Pets independently start grounded on the actual stone bridge at the existing bridge centerline, walk the 17-point authored north-end/descent route to the nearest genuine lakeshore public pad (-26.01635,154.9142,-860.5826) and walk back: 83.71 m horizontal each direction. Every waypoint has native collision-floor support; no mid-route reposition, jumping, speed override or accidental respawn. This is a useful route, not a portal or boss entrance.

## Authorization and limitations

Keep the owner label exactly **Bridge**; keep registry return and checkpoint references empty for both unreleased Xianhe and separate Tarot #23. No arena coordinate, new spawn, portal, gameplay enrollment or rewards selected. The exact bridge is owner-confirmed. Select and genuinely verify a concealed native approach/return outside the ordinary bridge deck, crowded markets and railway/ferry lanes. Preserve the existing bridge/shore access and its checkpoint. For the confirmed source site, certify actual flight/ground envelope and continuous approach in the fully assembled streamed world, real device visuals and LAN host authority before adding capture behavior. Do not add the next Tarot encounter while the owner's current Moldfang review gate remains.

Source main base `3fda4a04f7aa964d315611263befc9522bb4981a`. This is read-only test/documentation preparation (no production edits); full live Main, NPC traffic, LAN capture, model attack sweeps and physical hardware performance remain untested. Both native profiles exercise real Pet controller movement and regional runtime collision but not a GPU-rendered capture. 

### Verification

Godot 4.8 scoped native checks: **15/15 desktop-like and 15/15 mobile-like (30/30)**, both exited 0 without errors/warnings/leaks. Use disposable XDG data, and the native scoped test after normal project imports:

```sh
LIGHT_WORLD=0 godot --headless --path . --rendering-method forward_plus --fixed-fps 60 --script res://tests/xianhe_bridge_approach_qa.gd
LIGHT_WORLD=1 godot --headless --path . --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/xianhe_bridge_approach_qa.gd
```
