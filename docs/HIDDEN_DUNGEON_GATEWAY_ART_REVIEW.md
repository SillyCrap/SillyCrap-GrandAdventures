# Hidden dungeon gateway — separate authoring draft, not activated

Owner directs a hidden, architectural Chinese paifang gateway (not a floating rift). Source concept images supplied by the owner: asset cutout 1000061087.png and cave scene 1000061088.jpg (private concept references, not copied into the game or used as 3D surfaces). The gate should appear only at secluded later-route ravines, ledges or cave alcoves, well off populated roads. Survey actual height, stable footing, exit route and clearances before picking any placement. No minimap waypoint, town sign or auto-activation.

## Existing source and actual derivative

The art draft is a real Blender 3D authoring model, separately built from original in-repository donor geometry and newly modeled reliefs. It uses only existing project source assets, not downloaded commercial art or pasted concept cutouts. Donor source paths:
- `assets/models/kit/dock_gate.glb` — central curved tile roof, retained 15,496 / 21,042 faces.
- `assets/models/kit/cliff_gate.glb` — two curved tiled side roofs, each retained 4,390 / 7,026 faces.
- `assets/textures/painted/rock.png` and `assets/textures/painted/snow.png` — stone/snow maps.
Original donor meshes and UVs are unchanged. SHA256 from actual source binaries and map bytes are recorded in `docs/asset-audits/hidden-paifang-authoring.json` and checked against the project source manifest. Existing repository inclusion is provenance, not a separate third-party license certification.

The draft adds four masonry pillars, stacked stepped plinth and individual stair treads, raised stone dragon relief (coiled bodies, repeated individual scale ridge geometry, claws, heads, horns and whiskers), central sculpted demon mask and horizontal dragon frieze, geometric fret trim, stone/snow material. The central bay is nominally 3.2 m wide at the structural piers, before decorative protrusions. The full preview includes an editable rectangular vortex plane (sampled from the actual separate shader), dimensional pink/jade branching lightning, spectral hand/claw meshes with curved digits, and floating rubble geometry. It contains 424 authoring objects, 44,072 raw mesh vertices, 45,407 raw mesh faces and 160 editable curves. These are pre-modifier, pre-bake figures, not a measured runtime triangle count.

The 1400×1010 Cycles image shows the actual authoring draft on a neutral winter review floor, not the real game. It is brighter and cleaner than the owner's shadowy cave, so deeper weathering, uneven damage, dark fog and atmosphere still require refinement. No runtime fog or animation is claimed. The packed editable Blender master preserves six images, including the original donor textures and exact generated shader sample. It is not a Godot-ready binary.

## Reproduce offline

Run from repository root, with Python NumPy/Pillow and an EGL/GLES3 driver available:
```sh
python tools/art/gateway_vortex_gles.py /tmp/hidden-paifang-vortex
mkdir -p /tmp/hidden-paifang-source
cp assets/models/kit/{dock_gate,cliff_gate}.glb /tmp/hidden-paifang-source/
cp assets/textures/painted/{rock,snow}.png /tmp/hidden-paifang-source/
blender -b --python tools/art/build_hidden_paifang_review.py -- /tmp/hidden-paifang-source /tmp/hidden-paifang-vortex/portal_01_raw.png /tmp/hidden-paifang-review
```

New `shaders/dungeons/gateway_shadow_vortex.gdshader` is separate from the already committed inactive portal entry groundwork. Five identity seeds, two times and both color transfer paths rendered at 768² using the exact source fragment kernel in EGL OpenGL ES 3.2 Mesa llvmpipe. All five have dark opaque centers, zero border alpha and both localized pink/jade pixels; transfer MAE ~0.00105 and temporal changes ~63–66%. Godot 4.8 headless native resource smoke loaded and assigned this shader without error; not a graphical-renderer/physical-device test.

## Before production

- Weather and damage pass, more selective dark stone hues, real local rolling shadow fog, and actual localized animated electricity/ghost claws and floating stones. The architecture remains dominant; no freestanding slit.
- Preserve the packed high-detail master. Bake material/normal details, consolidate static reliefs, prioritize source-derived LODs rather than replacing them with crude proxy art. Confirm owner approval.
- Integrate under the real terrain-mounted building assembly using current native building ownership/collision conventions, no replacement of the inactive registry. Native COORDINATE/safe terrain survey and doorway body clearance, local/host entry and exit tests, GPU visibility and real device performance are separate milestones.
- Five exact dungeon IDs, tool-conversion rewards and Tarot/capture separation remain the existing inactive groundwork. This art adds no quest reward, checkpoint mutation, dungeon completion, portal spawn or world placement.
