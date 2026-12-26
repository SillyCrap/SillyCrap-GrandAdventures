# East Terraces: dry timber crossing after v0.5.3 playtest

The player screenshot with whitewater coming up through a wood-planked bridge was reproduced in Cow Folk **East Terraces / FarmTerraces**, not Alf's Plateau or the High Lake. The adjacent screenshot's narrator line is triggered by `FARM.BOX`, x>48, z>-4 and y>19. The actual generated upper `LANE_UP` timber bridge crosses the stepped stream immediately below its source. It ran from world xz (85.64,19.86), y19.73 to (83.37,14.37), y21.03. Although the road builder used the nearest river centreline height, the wide rendered cascade upstream was higher than that deck. Sampled all actual generated river triangles across the plank width: 372 of 924 samples intersected or nearly touched the water, with the water up to **0.835m above the deck**.

`scripts/world/farm_land.gd` moves the crossing a few metres downstream and keeps the original barn/top-yard endpoints, both real wooden bridges, current bridge art/rail/collision constructor and authored river stream and cataract. No masking the waterfall, raising only a render mesh or reducing water quality. Three exact river ribbon byte digests match before/after. New upper bridge begins xz (82.97,21.20), about y19.57. The lower bridge remains unchanged and dry.

## Native acceptance

Actual FarmTerraces scene construction, source `Pet` Stiffles and Chef Whiskers at 60 fixed physics ticks, no jump or relocation between waypoints. Walked the full original barn-to-top-road and reverse. Upper route maximum rise/run .400. Native ray probes through both sides of the upper timber bridge: 12/12 supports and 8/8 rail barriers. Upper water coverage 800 overlapping polygon samples, every one with ≥1.411m clearance before shader displacement; lower bridge ≥.378m. Combined exact Lower callback + installed stair/rail source test returned **16/16** and exit 0. No errors in the final native log. No real device/rendered screenshot tested.

Separate exact Lower-aware plan comparison with existing `assets/land/lower_slopes.res` SHA256 `082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151`: 226 changed grid cells confined to x76–91, z9–43, nearest changed cell 16.949m inward, all 4534 boundary samples (rim <6.4m) exactly unchanged. Thus no evidence requiring a new sculpted Lower mesh from the internal road correction alone; final boundary/stream native gate still required.

## Bake and release gate (source fix only; no package/release now)

Farm native plan fingerprint changes. Dock is dependent on Farm's seam even though the tested seam stayed identical. The final source cache manifest hashes every script, so do not reuse v0.5.3's region package or sign a new release using the old proof. Runtime cache rejects stale plans, preserving original ordinary Works fallback; don't weaken that gate. Rebuild Farm and Dock plus the other four owned source packs for each frozen **final** source/profile (after animation work), in fresh disposable XDG user data using exact selected original Lower hash:

```sh
# Linux/Windows desktop native reference authoring, repeat for every region.
LOWER_SHA=$(sha256sum assets/land/lower_slopes.res | cut -d' ' -f1)
for region in lantern jade bog farm dock stump; do
  godot --headless --path . --script res://tools/land/pack_region.gd -- \
    region=$region lower_sha=$LOWER_SHA \
    source=user://region_bakes/$region.res out=user://land_cell_packs/$region
done
# Android-equivalent native source authoring, fresh separate XDG user data:
# same loop, LIGHT_WORLD=1 godot ... --script res://tools/land/pack_region_mobile_reference.gd
```

Author tool internally plans Lantern → Farm → Dock dependency order including exact Lower callbacks. Run `tests/east_terrace_bridge_qa.gd`,
`tests/farm_terraces_qa.gd -- part=edge`, actual final source native title-selected world/stream checks and profile-native packaged reference checks.
Then use `tools/land/prepare_shipped_cache.gd` and the exact joint physical-stream source-pinned artifact author procedure in [SHIPPED_PHYSICAL_STREAM_AUTHORING.md](SHIPPED_PHYSICAL_STREAM_AUTHORING.md), [PHYSICAL_STREAM_FINAL_AUTHOR_CHECKLIST.md](PHYSICAL_STREAM_FINAL_AUTHOR_CHECKLIST.md), and [SHIPPED_CACHE_PACKAGING_PROOF.md](SHIPPED_CACHE_PACKAGING_PROOF.md). Existing raw lower asset remains unmodified; regenerate proof manifest/source hashes, don't overwrite old package. Nothing published or exported for this source-only bug correction.
