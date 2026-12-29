# Dragon King's Vault surroundings revision

Owner feedback: the out-of-bounds cave looked fake. This revision retains the previously verified independent scenic review, owner seat semantics, two real moving platforms, water height, entry/return, recovery, receipt, and verified collision transforms. There are no new campaign coordinates, story reward, checkpoint, or runtime activation.

## Art changes
- Larger irregular sculpted coved reservoir and high connected vault rather than a flat-radius cylinder. Three actual water-fed side/rear grottoes with tiered distant temple roofs, ruined carved supports and authentic existing stone bridge/gate profiles. The geometry continues outside walkable floors into the distance; there are no billboards of whole backgrounds.
- Authentic existing cave-rock and overhang mesh profiles sized by measured AABB; wet and dry relief with current headwall albedo, decoded packed normal/roughness, and footing/plank PBR. The actual water surface continues behind the irregular real shoreline. Solid grounded carved island foundations hide the artificial underside of each original court collider. New ashlar paving varies size, block corners, seams and albedo while keeping the original exact collision grade.
- Existing native cave-honey mesh and original Bee-lantis fluid material in two visible thick honey spills at real scenic cliff locations, not substituted generated nectar. Main dragon fountains remain flowing water with soft layered transparent curtains and real local impact mist. Actual preexisting SmokePlume controller, plume shader and smoke atlas animate puffs. New mist/stream shaders are local derivatives; no global fog filter, no screen overlay and no cross-player camera mutation. Thin dimensional purple eddies blend into predominantly gold reservoir. No full physics fluid solver, no cross-view overlays, no performance claim.
- Local pressure/exhaling effect accepts `set_dungeon_breath(pressure:float, exhaling:float)` (0–1 each) and `clear_dimension_breath()`; `set_dimension_breath(amount)` remains compatibility alias. External driver owns pressure/phase; the local standalone fallback when a seat owns the chamber is a smooth 4-second inhale, 2-second hold, and 6-second exhale. Water shading, curtain offsets, mist shading and the original honey material flow speed are visual only. No character, camera, actor, water level, collision, saved checkpoint or puzzle transform is changed by breath. Per-view screen effects are a separate host concern.
- Visual quality remains an evolving playable stage, not a claim of concept parity. No actual handheld/frame-time or full Main physical co-op test.

## Scope reproduction
Use the unchanged repository review builder described in README; its manifest now includes all added authentic canonical resources and the two additional standalone native checks. Launch native art capture through the builder's review/capture_native.sh or review/capture_xorg.sh. The screenshot fixture uses exact real native scene and deliberately sets puzzle-state visuals only; actual native QA drives the route.

```sh
godot --headless --path /tmp/dragon-vault-review --script res://tests/dragon_vault_breath_qa.gd
godot --headless --path /tmp/dragon-vault-review --script res://tests/dragon_vault_collision_fingerprint.gd
```

The original stage and revision each print native nonzero collision layer bodies' class, transform, shape and sizes; sort/hash comparison is exact. Existing production assets are referenced in their original canonical paths, never duplicated as new art. The exact donor Git/hash provenance is recorded in donor-provenance.json.

## Verified revision results
- Exact 54-input review builder passed source-hash verification from an independent canonical dependency mirror. All 13 added canonical sources separately matched existing Git object IDs at main 80597836db63b19dfe4deb18e023ee85fec62220.
- Native Godot actual scene 33/33; native real framed portal local + authenticated loopback ENet 71/71; breath shader-control/physical-state test 11/11. All 22 nonzero-layer collision rows (world transform, type, layer, mask, shape sizes) are identical, zero-byte diff. These checks retain the actual local/authenticated remote physically walked water/raft/bridge/pearl/exit route.
- Four revised native Godot Compatibility actual viewport frames captured through Xorg/Mesa llvmpipe, at the exact native review cameras. The warmer pool includes purple eddies and the far vistas include actual modeled honey flows and dim real roofs. Source authoring review only; no live world placement, checkpoint changes or recipe/unlock.
