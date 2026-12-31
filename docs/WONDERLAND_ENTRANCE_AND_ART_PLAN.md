# Wonderland: entrance survey and art plan

**Owner handoff, Dec 29 20:17 CST: Claude owns this idea and placement.** Claude, please find a suitable location in your newest authored world and build the Wonderland entrance/realm using the improved assets. The owner's exact reference is [here](refs/wonderland-owner-concept.jpg). Prefer a hidden floating rock reachable by Larry's stock fart flight, with a physically enterable hollow tree and safe return. The candidate sites below predate today's world rebuild; re-evaluate them or choose a new place, not a mandatory location. No door-key/character-reward decisions yet. Dot will not overlap the world work.

**Newer (Dec 30, night): the owner has sent all five character pictures and wants the rooms built around them. Who's behind which door is settled: see [wonderland.md](wonderland.md#for-the-other-agents). Where this page still calls door-to-character assignments open, that page counts.**

**Owner update, Dec 30 14:34–14:36 CST — reward roster confirmed.** Defeating the five dimensional beasts is tied to obtaining five new playable unlocks **in Wonderland**: Kai the Cock, Whe Tu the Rabbit, Hue the Tiger, Long the Dragon and She the Snake. The original concept filenames are listed in [Character bible — Wonderland unlockable characters](CHARACTER_BIBLE.md#wonderland--five-unlockable-characters-owner-dec-30-14341436-cst). Owner will supply 3D models separately. This supersedes the earlier uncertainty about the reward roster; exact door/key acquisition and one-to-one assignments, Wonderland puzzles and per-player/co-op progression remain unassigned. Do not auto-award new playable characters at beast defeat or implement models/abilities without the owner asset/design. Goddard is an independent mansion feeding unlock. Claude remains responsible for Wonderland world placement and design, Dot for quest/reward integration, Astra for rig/motion after model handoff.

**Owner, Dec 30, about 17:45 CST (to Claude).** "There should be doors. I don't have concepts to the other side other than that where you get new characters for the hard work. It should be a demented version of Alice in wonderland." Claude is building it now: the place chosen, the ravine and its five doors are in [wonderland.md](wonderland.md). Everything below is the older survey.

**Owner, Dec 30, late (to Claude, after the first pictures).** "Make sure everything is errie here."

**Planning only.** Read-only source scout pinned to main `e36cdfedc8a69a76f80594f5960d8fafdbd61bd6`. No Wonderland source, placement, terrain changes, activation, new flight power, key, unlock/reward assignment, checkpoint or release. Do not disclose hidden discovery coordinates in player-facing hints. The owner supplied the Wonderland reference: a fall through a vast hollow tree into an impossible forest ravine, floating stone islands, suspended lanterns/chains/ladders, inverted tea table, checkerboard doors, an eerie mouth tree and vivid crystals/jade-purple energy. These are visual and traversal targets, not a license to invent a completed campaign.

## First source survey after LAN work

**Recommended candidate, not selected:** rear north notch of central Spires, away from Walter's public Flight Lookout. The original `scripts/visual/spires_gorge.gd` source expresses the existing gorge in local axes from (-8,-576): AXIS=(.96152,-.27472), SIDE=(.27472,.96152), SPAN=65.521. At (u,v)=(82,-45), launch survey XZ=(58.48,-641.80); proposed small isolated rock center (92.5,-45) gives XZ=(68.58,-644.68), 10.50 m center-to-center. The source notch's analytic cut is 0 at launch and ~0.88 toward its original 73 m gorge-depth floor at the rock center. These are source-derived positions and calculated cut weights, **not measured baked surface elevations or verified flight clearance**. Measure actual native support, collision and visible mesh at the launch before choosing rock height, and keep a wide real landing near the same Y (target ±0.5 m) in both directions. Determine actual edge-to-edge gap from the final geometry.

The rear position v=-45 is outside the public gallery spans |v|≤13.25, east covered bridge v=-9.02, original ropes near v=0 and lower inhabited cliff streets v=+27.75..38.5. The farm/club are east of x≈122. Existing hand-built north rock ribs reach about v=-40.4: verify the genuine rendered and collision triangles, no obscured flight or inaccessible approach. Preserve them, vegetation, all public routes, original wind route and the five existing dungeon sites. If no off-road traversable native launch or air envelope exists, reject rather than fill/flatten or move established geography.

**Backup:** remote Chick shoulder, earlier actual assembled-world connected source route reached XZ=(121.30,-519.50), near native sample (121.25,83.16424,-519.40). Previously rejected walking footprint endpoint (128.75,-527.495) is 10.928 m away. A new independent floating island around the native launch height (~83 m) could work if true empty aerial clearance is found. That old walking gap is a connectivity result, **not proof of open air**; no rejected gate/stairs reused. Verify camp access/vegetation/road separation and clear return. Native evidence recorded in `docs/asset-audits/late-dungeons-current-source-placement-review.md`.

**Do not use:** the occupied Cloud Dock floating-harbour bridge and public freight/pier corridor (first tie-to-isle shore span ~36m, and busy public destination); old Glacier shoulder (~16.24 m disconnected with ~10 m elevation difference); rejected Alf foothold (actual source Boots & Pants deck collision); early public chasm (existing Larry glide/reward). Keep Wonderland discovery and the existing transport/dungeons independent.

### Authentic movement and acceptance

Current Larry Pet code uses GLIDE_TIME=1.4 s, GLIDE_SPEED=11 m/s (15.4 m ideal horizontal ceiling, **not measured reach**), acceleration, limited steering, ground tap upward velocity 7 m/s easing to 0.8 m/s and reverse-intent cancellation. Approximate integrated ground-tap climb ~1.9 m, so a 10–11 m same-height survey is sensible rather than a maximum or uphill gap. No new buff, jump or physics modifications; prove the real original input. The existing Spires public wind boost is separate (17 m/s for 2 seconds) and must not affect this trial.

After LAN tests release the native slot:

1. Exact current resident Main, genuine native height/support rays and capsule paths; compare baked visual triangles as well as collision. Find a continuous original off-road approach and safe supported walkable launch. Verify sightline concealment from public roads, no ordinary route/club/farm/dungeon intersection. Reject if a major visual rock hides/blocks the path or if source footing cannot be reached.
2. Prototype actual small sculpted floating stone with real visible landing and matched static or physically carried collision. Survey initial stationary geometry; only add gentle bob if native phase alignment, carrying and return are proven. Compare original source footprint, nearby collision and routes.
3. Real controlled Larry launch and return, stock parameters; no mid-flight placement/teleport, no wind-boost lip. Record actual travel distance, height/landing, steering and release, miss and ordinary last-checkpoint recovery. Repeated landings, no invisible floor, no forced camera. Test ordinary characters/alternate traversal honestly; no new ability or reward mapping. A deliberate tree-fall threshold must be distinguishable from an ordinary fatal drop.
4. Test one-seat entry/early exit, independent other seats and cameras, legitimate re-entry, direct physical return or fail-closed ordinary supported checkpoint recovery, obstruction, save/reload and later actual LAN/native streamed/platform compatibility before campaign activation. If character can change inside, provide a safe validated escape, not a forced Larry-switch trap. No new in-Wonderland checkpoint unless the owner explicitly decides it. No current proof of those behaviors.

## Art direction: original native geometry first

- **Hollow tree and shaft:** commission/build original continuous carved hollow hero trunk, interlocking rough roots and bark seams, tooth-like exposed wood and real walkable threshold. Use authentic mangrove source bark/normal and roots, not a giant scaled closed tree or image billboard. Light through asymmetric openings; show the descent unfold via hanging practical lanterns, chains and glimpses of impossible architecture. Keep the traversable route physically legible. Use original wood grain and end-grain in broken roots.
- **Expansive forest ravine:** hand-place nonidentical layered stone silhouettes, suspended islands with old roots, ladders and swaying cords, deep atmosphere and actual crystal geometry. Foreground has fine high-quality detail; retain readable player-scale geometry and friendly performance using verified lower source variants only for distant repeats. Keep the source world recognizable outside; surreal interior should feel genuinely distinct, not a reskin of five existing dungeons.
- **Impossible tea court:** bespoke hollow/ornate teapot, cups, table with clipped-in cloth and opposing/upside-down attachment geometry, not the wearable teapot used as scenery. Begin with inverted props and supported ordinary player gravity; prototype real gravity switching later in isolated native locomotion/camera if desired. If physical movement on inverted surfaces is eventually approved, prove continuous collision, control mapping and recovery per seat before activation.
- **Mouth tree and doors:** original modeled mouth-tree facial/root silhouette, checkerboard masonry doors with full geometry and working interaction only after gameplay approval. Glowing crystals physically rooted in cracks, jade-purple sparks and soft atmospheric depth; no full-screen overlay masquerading as scenery or global tint affecting other players. Unique room rules, door keys and rewards remain undecided.

### Reusable owner-source and verified asset lineages

| Surface / asset | Exact existing repository donor and provenance |
|---|---|
| Sculpted rock | `assets/models/dungeons/original_rock_packs/{cliff_rock_balcony,cliff_rock_stairs,snow_curved_cliff,bee_honey_overhang}.gltf`, matching separately generated `*_runtime.gltf` variants. Owner Drive original cliff/gorge, snowy village, bee cave textured OBJ pack derivatives retaining original UV and shared source-derived 4K atlases; `docs/DUNGEON_ORIGINAL_ROCK_MODULES.json`, native source/runtime QA. Keep originals; choose fewer high-detail near modules, verified reduced distant ones. |
| Floating stone authoring | Existing `tools/land/sculpt_sky_harbour.py`, `scripts/world/sky_harbour.gd`, `assets/models/sky_harbour/{a,b}_solid.res` with matching visual/light mesh resources show a genuine native rock/collision and carried-body workflow; do not move/retarget those existing world-positioned islands or their ferries. New small island requires its own sculpture. |
| Outer notch material | `scripts/visual/spires_gorge.gd`, `assets/textures/cloud_dock_stone/{headwall_albedo,headwall_relief}.webp` (source normal RG, roughness packed B, not a StandardMaterial RGB normal), `assets/shared/world_detail/snow_02_*.webp`; reuse exact existing stone/snow shader conventions. |
| Real leafy trees / roots | `assets/shared/world_detail/bog_plants/mangrove_tree/mangrove-tree.gltf` (45,786 original triangles), `mangrove-stilt-roots.gltf` (10,284 original triangles), shared `mangrove_bark_color.png`, `mangrove_bark_normal.png`, alpha-leaf color/normal. Tevy red mangrove CC0 exact source; `docs/bog-mangrove-root-source.json` with original/derived hashes. Roots must attach to real trunk geometry. Use full donor for supporting trees; custom giant hollow hero tree is required. `assets/textures/land/bark.webp`, `bark_n.webp` and the authentic Bark014/TreeEnd004 PBR set in `assets/shared/world_detail/bog_props/firewood_stack_*` furnish grain and weathered cut surfaces, not fake procedural flat wood. |
| Lantern / hanging elements | `assets/building_parts/hanging/storm_lantern.glb` (33,902 full source triangles, original brass albedo/opacity, normal and metallic-roughness maps), `storm_lantern.json` and asset handoff provenance. `assets/shared/world_detail/bog_props/driftwood_chime.glb`, `assets/building_parts/yard/g3d_coiled_rope.glb`, `assets/models/kit/cave_rope_bridge.glb`. Real lamp illumination and restrained hanging motion. New chain/ladder assembly must visually attach to source geometry. |
| Ceramics | `assets/building_parts/yard/ph_ceramic_vase.glb`, `assets/shared/world_detail/bog_props/stoneware_storage_jug/stoneware_storage_jug.gltf` with exact actual modeled hollow shell and original PBR source provenance in handoff. Custom high-quality tea service still needed; don't treat a storage jar as a teapot. |
| Atmosphere / jade | `scripts/props/smoke_plume.gd`, `shaders/smoke_plume.gdshader` existing billow art; `assets/models/clouds/*` authored volumetric shape meshes, `shaders/bee_cloud_wisp.gdshader`, native `scripts/visual/jade_arc.gd` and existing `Mats.jadeite` optics. Adapt locally in original scene, reuse genuine source textures and bounded effect counts. |

No art donors loaded, reimported or edited in this scout. The prior native source notes establish provenance but not performance or fit in the new Wonderland scene; these must be measured with actual geometry and device tests once built. Keep original masters unchanged, no generic stand-ins.

## Exact pinned source scope

The following local script/metadata blobs were independently compared to the identical GitHub main pin; source-only verification for this scout. Earlier negative site review doc matched its existing staged copy.

```
c8de823cb5662435bfabf389472b179d5303046f scripts/pet.gd
9a03143c29a496460d884827ea0c352e3f355993 scripts/characters.gd
8975ae3cffac0a19631b1295e3a1416a5c682450 scripts/level.gd
1960348fdfc0d88e17d911ef793f16c1901d91fe scripts/high_mountain.gd
36cbb9e6acc46dce0aff26e4e0507e15a2498cf4 scripts/visual/spires_gorge.gd
910521dad556a690071ca1271debf6f59c0dd442 scripts/penguin_town_first_pass.gd
a9da36e74f94d97b4d7a7fdcd0138a0586d1bf2e scripts/visual/spires_covered_east_bridge.gd
d0d8d015864254a5ae04dec62b34a6f0bda1109a scripts/boots_pants_plan.gd
04cb15896b2712e64d6f70bc4bb1d68ee4247f0a scripts/alf_farm.gd
34eedca0db85506ea11f963d9357dd788f09cff1 scripts/chick_camp_landform.gd
0fd376d0b1664111a6c91c940353c959fa70d20b scripts/high_lake_landform.gd
036ceaec69697085ec1d8ab14986b1b257467bc1 scripts/dungeons/dungeon_catalog.gd
ce510e5e5bc00cc9bd4c580aea90bdaea64737cb scripts/world/sky_harbour.gd
31ad6b8421882bed0c78c6fe932626d92e9ea64e scripts/props/tree.gd
c223648bcb4f515ab386755528f6e159135b1192 scripts/pit_recovery.gd
d6661ecde7b54b396cec8c418ccbd25b6d6bf28a tools/land/sculpt_sky_harbour.py
3027777c9fed127f37bd02074eb36a332f5b18be docs/spires-wind-crossing.md
917769b8de48cb0aece877cbac14e84aa1533e2b docs/asset-audits/late-dungeons-current-source-placement-review.md
ddef3d2da9e3a01ffdee1692003bece34e31cc10 docs/asset-scan-handoff.md
670c0daf1d60aa7f499813a377d1177a783b0ad3 docs/bog-mangrove-root-source.json
4edd650a4eb515fd19739a862e5b62d3c7a727d7 docs/DUNGEON_ORIGINAL_ROCK_MODULES.json
8fcde9ec461c86ac78dad091d69c0e69e0d43763 docs/DUNGEON_ROCK_PACK_NATIVE_RUNTIME_QA.txt
85e3283ce0709951af9b4b46c65f357ff4ebb861 assets/building_parts/hanging/storm_lantern.json
2ea26d37bd6e116b633fd891ee90a611435c4df9 scripts/props/smoke_plume.gd
3338e6ba0a5b7b5f0145ab10dced337c7456383c shaders/smoke_plume.gdshader
9c76e2dec505d49df443748b7875e456b1f44543 scripts/visual/jade_arc.gd
```

No native test ran for Wonderland during this source-only survey. Re-pin current source before native survey; leave LAN work exclusive until released.
