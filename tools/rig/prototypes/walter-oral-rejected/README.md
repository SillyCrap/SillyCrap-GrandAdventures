# WALTER ORAL REBUILD — REJECTED VISUAL PROTOTYPE (2026-12-23)

Do not publish as production. Exact original scene assets were:
- regular: 7746660a892e1e86f5c39560183cff8d8f0d21d2
- playable: d3be006865d8023e72d144a4b00f09d2d9d34559

They each contain one authored weighted mesh with artificially fused jaw/tongue/cheek surfaces. Native /tmp/walter-anatomy/walter_fused_beak_diagnostic.gd measures worst original actual production closure stretch 32.87454× across a fused jaw/100% tongue edge; 303 oral indexed edges >1.6× at terminal closure. Previous texture-based tongue-only cut/cap was rejected.

Rebuild both with `OPENBLAS_NUM_THREADS=1 python rebuild_walter_oral.py original.glb out.glb`. Exact source-only preimage gate. It partitions original 18,237 exterior triangles (head 17,674; actual lower bill 197; actual tongue 366), preserving original position/normal/UV/texture and animation bytes. Lower bill and tongue rigid on their existing 24-control jaw/tongue skeleton, and original jaw/tongue influences transferred to head only on the surviving fused oral region. It reconstructs head/mandible/tongue cavity surfaces as 243/283/228 triangles with fitted closed contours of 51/59/48 edges. Lower bill and tongue each closed watertight two-face edge topology, 480/594 total faces respectively; no boundary or nonmanifold edges. Head retains one pre-existing outside boundary and four original nonmanifold edges.

Candidate regular: 4593d21574881e5df501585471497ca0c32a9261; playable: 86d7f560d7b706adf6edcb307b62fc5ff47c488b. Native `WALTER_SOURCE=path godot --headless --script walter_oral_rebuild_diagnostic.gd` gives 9/9 in both variants for fitted open-to-closed transforms, zero body leakage, zero severe >1.6× strain, max ratio 1.000019×; actual jaw moves .08023m and tongue .10148m. Existing real 2-seat Pet and regular NPC speech/open/close modifier QA 8/8, original animation role only.

Visual gate FAIL. `close-up3.jpg` original candidate native front and two side views at open/half/closed: open tongue shape mostly retained; closed lower bill still overlaps/gapes at corners, and reconstructed chin shows a jagged white patch. Candidate body and shell need sculpted coherent anatomical chin surface projected from original feather texture plus better fitted upper/lower bill lip-edge curves, not another arbitrary fill cap. The joint fit (target -0.7874 rad, local +.007 Y/.0085 Z, tongue tucked and scaled .72) is diagnostic only, not shipped script. Never call these structurally tested candidates finished or load in live game. 
