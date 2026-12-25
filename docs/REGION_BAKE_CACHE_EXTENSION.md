# Regional cache proof extension — Jade Valley and Honey Bog

Scope: the exact offline authoring proof in REGION_BAKE_CACHE_PROOF.md, with **no production activation**. Sequential actual source-only native runs were added for Jade and Bog, on recovered main 2ce4088 and Godot 4.8 stable. Only the raw procedural geometry/scatter slice is cached; original plans, hydrology, bridge/road routing, cave-mouth integration and live callbacks are not replaced. No full scene or whole-world process was launched. No binary packs are committed.

| Region | Exact checks | Near/plain pairs | Exact near collision triangles | Scatter instances | Variant meshes | Actual live plan | Uncached raw generation | Validated pack read |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Jade Valley | 226/226 | 15 | 86,174 | 133 | 102 | 1.664 s | 1.303 s | 0.334 s |
| Honey Bog | 199/199 | 12 | 54,818 | 180 | 90 | 1.301 s | 1.033 s | 0.261 s |

Together with Lantern 267/267, 692 native checks. Exact surface buffers, near collision faces, scatter transforms/custom data and variant buffers match baseline, including authored willow/bamboo placements in Bog. Negative tests reject altered lower seam, wrong source digest, changed geometry and changed quality. Live hydrology collection and roads remain untouched through read/publication; neither route/cave-entry certification nor global FPS is claimed. Jade source plan contains 1 river, 8 roads, 2 bridges; Bog contains 4 roads and a lake, not a terrain river. Representative focused raw read gain 3.90x Jade and 3.96x Bog. This is only about one second saved per region; the broader Valley/Bog/Cave/Spires startup bucket remains ~26.55 s elsewhere in full-world profiling and will require separate work.

Reproduce in isolated user data, no existing output overwrite:

```sh
for region in jade bog; do
  godot --headless --path . --script res://tools/land/pack_region.gd -- region=$region lower_sha=082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151 source=user://region_bakes/${region}_proof.res out=user://land_cell_packs/${region}_proof
  godot --headless --path . --script res://tests/region_cache_extra_qa.gd -- $region
done
```

Both returned 0. Jade displayed the same intermittent isolated autoload cleanup warning as the first Lantern run at process exit, no assertion or script failures. Bog had no exit warning. Future runtime admission still requires actual multi-seat physical route/cave-mouth validation and memory ownership/material dedup; this is an additive authoring/QA proof only.

