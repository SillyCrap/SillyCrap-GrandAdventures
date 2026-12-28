# Hidden paifang — atmospheric variant and structural scale proof

This supplements the initial neutral authoring draft, not the production game. Keep both editable masters. `tools/art/darken_hidden_paifang_review.py` operates on the packed neutral master, never overwrites it, and creates a separate atmospheric Blender master and real Cycles render. It darkens the underlying stone materials, thins dimensional bolt curves, replaces solid spectral bodies with noisy/translucent edge-emission materials, introduces seven bounded procedural volume banks at the foot of the gate, and uses localized physical pink/green/violet lighting. No post-render pixel painting, live game placement, default activation or performance assertion.

Reproduce from the packed master output of the original authoring script:
```sh
blender -b /tmp/hidden-paifang-review/Framed-Gateway-Authoring.blend --python tools/art/darken_hidden_paifang_review.py -- /tmp/hidden-paifang-dark-review
```

## Actual native structural geometry (not final art export)

`tools/art/geometry_review/export_structure.py` evaluates the actual authoring curve and mesh geometry, converts and consolidates the solid structural pieces, excludes energy/ghost/rubble/preview elements, clears materials and exports a geometry-only GLB for scale inspection. It is intentionally not a production GLB, since procedural source shader maps still need baking and collision performance needs review.

The Blender evaluated mesh measured 76,986 vertices / 76,256 polygons pre-triangulation. Godot 4.8 loaded that GLB via native GLTFDocument, created its actual triangle mesh collider, measured the imported bounds at **8.886557 m wide × 5.394066 m tall × 3.191215 m deep**. All **121 / 121** native horizontal raycasts passed through a deliberately conservative central opening from x -1.0 to 1.0 m and y 1.0 to 3.0 m; a control ray through the central pillar hit. This proves a real geometric space through the current sculpt, not hero capsule fit, step traversal, actual terrain grounding or network admission. It excludes runtime material fidelity, render effects and collision optimization. No gate placed.

Reproduce geometry-only fixture independently:
```sh
mkdir -p /tmp/paifang-native
blender -b /tmp/hidden-paifang-review/Framed-Gateway-Authoring.blend --python tools/art/geometry_review/export_structure.py -- /tmp/paifang-native/gateway_geometry_review.glb
printf 'config_version=5\n[application]\nconfig/name="Gateway geometry review"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > /tmp/paifang-native/project.godot
cp tools/art/geometry_review/test_structure.gd.review /tmp/paifang-native/test_structure.gd
godot --headless --path /tmp/paifang-native --script res://test_structure.gd
```
See exact outputs in `docs/asset-audits/hidden-paifang-geometry-native.log` and `docs/asset-audits/hidden-paifang-geometry-export.log`. The Blender export used uncompressed GLB; optional Draco library was absent, did not prevent export, and native load succeeded.
