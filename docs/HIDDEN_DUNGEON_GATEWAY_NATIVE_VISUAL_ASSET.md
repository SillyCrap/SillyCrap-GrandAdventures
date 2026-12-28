# Hidden paifang — native visual-only static structure candidate

A high-detail visual-only 3D GLB has been created from the darker packed Blender authoring master. It is not a complete portal, dungeon, collision asset, or placed world object. There is no auto-activation, checkpoint mutation, tool reward, route marker, or automatic landscape placement.

## Actual retained architecture and PBR

The original owner-inspired darker master is preserved separately (including editable dragons, demon face, curved donor eaves, snow materials and atmosphere). The static architecture candidate combines all 354 physical source objects to **one mesh surface and one glTF standard PBR material**. Vortex plane, dimensional lightning, spectral hands, fog, levitating rubble, preview floor/rubble, lights and cameras are excluded from the GLB. Use the separate dormant vortex shader and later native animated effects, not an opaque baked door.

Source procedural stone/snow albedo, roughness and tangent-space normals were baked at **4096×4096** into one new atlas. All three maps are embedded in the GLB (glTF's roughness in green channel). Atlas is primary TEXCOORD_0 for Godot's standard PBR binding; the distinct donor SourceUV remains TEXCOORD_1. Both UVs are retained in the exact final GLB. There are no external image dependencies. The donor assets are the unchanged in-repository dock and cliff curved roof sources documented in the original art review; no downloaded artist model or blind reuse of a concept cutout.

A second independent Blender reimport verifies every retained source roof position/UV pair against the authoring master with 0.1 mm world-space tolerance and 0.0001 UV tolerance: **46,488/46,488** central roof, **13,170/13,170** on each side, **72,828/72,828** total. The actual evaluated structure's 76,986 source vertices/76,256 polygons become 156,549 GLB vertices and **120,500 triangles** after triangle conversion and UV seams. This is a high-detail master, not a final platform performance or LOD claim.

Exact candidate: `assets/models/dungeons/hidden_paifang_stone_structure.glb` (separate binary review package; only add when the authorized repo transport supports it). 31,128,228 bytes; SHA256:
`ad4c42477d78c6033ccb8cffbe8827db31fb8ba2ec90e00e31a691e0df75a9d7`.

## Native QA

Native Godot 4.8 GLTFDocument loaded the actual final binary and imported all three embedded 4096² textures with normal mapping enabled, one mesh surface, UV1 and UV2 on every vertex. Actual imported bounds: **8.874689 m wide × 5.364189 m high × 3.191215 m deep.** Native triangle collision was generated *only in the QA fixture*: 121/121 horizontal rays across a conservative 2 m wide and 2 m tall central aperture passed; positive pillar ray hit. This does not certify real player capsule fit, walkable steps, actual terrain grounding, final collision or entry/return.

## Reproduce from dark packed master

```sh
blender -b /tmp/hidden-paifang-dark-review/Framed-Gateway-Shadow-Fog-Master.blend --python tools/art/bake_hidden_paifang_structure.py -- /tmp/paifang-baked 4096
python tools/art/inspect_hidden_paifang_glb.py /tmp/paifang-baked/HiddenPaifang_StoneStructure.glb
blender -b /tmp/hidden-paifang-dark-review/Framed-Gateway-Shadow-Fog-Master.blend --python tools/art/verify_hidden_paifang_roof_uv.py -- /tmp/paifang-baked/HiddenPaifang_StoneStructure.glb
blender -b /tmp/hidden-paifang-dark-review/Framed-Gateway-Shadow-Fog-Master.blend --python tools/art/render_hidden_paifang_reimport.py -- /tmp/paifang-baked/HiddenPaifang_StoneStructure.glb /tmp/paifang-baked/HiddenPaifang_BakedReimport.png
mkdir -p /tmp/paifang-native-visual
cp /tmp/paifang-baked/HiddenPaifang_StoneStructure.glb /tmp/paifang-native-visual/
printf 'config_version=5\n[application]\nconfig/name="Gateway visual review"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > /tmp/paifang-native-visual/project.godot
cp tools/art/test_hidden_paifang_native_visual.gd.review /tmp/paifang-native-visual/native_visual_qa.gd
godot --headless --path /tmp/paifang-native-visual --script res://native_visual_qa.gd
```

The baked maps have no separate external requirements. Source and dark master can be regenerated with the original documented art tool chain. The exact high-quality master and candidate are retained independently of any future mobile-derived mesh/texture LOD. Actual visual fidelity test retains the original lights, weather, camera and non-exported effects as a controlled authoring scene and replaces only the architecture with the GLB reimport. It is not a screenshot of the game or a runtime VFX test.

## Remaining work

Choose actual secluded later-route locations and survey real terrain, player dimensions, per-seat checkpoint/return validity, safe volume and entrance clearance. Build optimized static collision and separate dynamic effect nodes after placement approval. Use measured device benchmarks to derive LOD and texture variants, not replace this high-detail master. No hidden dungeon is active.

## Verified authoring appearance of the exact final GLB

The exact final native-compatible TEXCOORD_0 GLB was reimported into the dark master, with only static architecture removed/replaced: 1400×1010 Cycles 64 samples. Visual review showed the same raised dragon relief, demon mask, dark weathered stone, individual snowy eaves, steps, and apparent material detail, with minor differences in texture sampling. Full-frame RGB mean absolute difference **0.00990** (0–1 scale); selected architectural rectangles MAE **0.01857**, with a 95th-percentile absolute channel difference **0.05882**. These are descriptive offline pixel comparisons, not a device or runtime benchmark. Exact render hashes in `docs/asset-audits/hidden-paifang-visual-comparison.json`.
