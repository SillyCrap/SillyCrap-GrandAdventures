# Conservative building-level occlusion / HLOD investigation

> **Dec 30:** houses from the building maker do hide what's behind them now, on PC and phone (`scripts/buildings/building_maker.gd`, `_hides`; the ground of Three Lantern City with `land_cover.gd`, `beneath`).
> The gates below are kept to: only solid panels, floors, roofs and foundations, never a box round the house; checked against the near and the far mesh from all round (`tests/buildings_qa.gd`); gone while a
> window's broken; gone with the house when it's put away; and off in the view of anybody who can't see the world's layer (`scripts/visual/hides_what_you_see.gd`, `tests/hides_what_you_see_qa.gd`). Ordinary
> `Architecture.house` buildings aren't changed: what's below is still about those. Measured in the phone renderer, market square: 976,000 → 718,000 triangles. Not measured on a real phone.

**35/35 native geometry and camera-gate checks. QA-only; no runtime occluder enabled, no game rendering changes, no GPU/FPS or full world claim.**

## Actual existing optimization inventory

- `scripts/land_cover.gd`: terrain occluders below minimum local sampled heights, with explicit cave/bore exclusion rectangles. This is spatial render occlusion, not a collision replacement. `scripts/main.gd` enables occlusion culling on player viewports.
- `scripts/world_budget.gd`: existing static mesh batching by material/format/cell (26m) and grade; 42m foliage-group splitting; visual distance ranges by size; light fades. Unknown shader/materials, script-held objects, dynamic bodies, skinned meshes, animated parts and named pieces have protections. Alpha-scissor may be a valid render batch, but must **not** be assumed to be opaque occlusion geometry.
- `scripts/buildings/building_maker.gd::_node`: actual building meshes already have Near/Far LOD thresholds based on footprint (~38–90m near threshold under ordinary settings); finite far range (at least 420m), shared collision and functional doors separate from selected mesh. Proof must apply to all LODs; no whole-town bounding boxes.
- `scripts/land/dress.gd::put_batch` already uses near/plain/speck visual LODs and finite cell ranges. `scripts/land/rocks.gd` actual crags/boulders have multiple lobes and near/far tessellation. `shaders/land_rock.gdshader` has up-to-0.195m authored snow vertex displacement. `scripts/buildings/rock.gd::pile` creates visually chipped irregular blocks with convex gameplay collision hulls that are not proof of actual opaque volume. Skip these for now rather than using an LOD AABB through gaps, cave mouths, trails or bridges.
- Ordinary `Architecture.house` uses native `ClosedRoom.shell` for opaque thin wall panels with actual window apertures and furnished glass-room interiors. The original collision envelope intentionally fills the house, including the window openings. It is exactly the wrong geometry to use as an occluder.

## Native authored geometry proof

Actual Godot 4.8 stable `6b1d9928d` fixture instantiated original native `Architecture.house` factory at Alf farm shed dimensions (4.3×3.45m, 1 storey) and Wind Bell taller home dimensions (9.15×6.6m, 3 storeys), plus Medusa's separate solid style as a negative selection control. No mock meshes, no placeholder materials, no full world. It matched native triangle arrays from the actual exterior shell meshes against the exact closed-room authored BoxMesh panel construction, preserved original plaster shader/material (displacement zero, no alpha/depth bypass), windows and collision records.

Strictly inset all faces by 1.8cm. Only the resulting solid panel sub-boxes become geometric candidates, never whole house envelopes. Native `BoxOccluder3D` resources were constructed but no enabled world occluder was added. Results:

- 30 candidate wall panels across four actual native shell meshes.
- 450 window aperture rays, five-by-five sample grid at three view angles per actual aperture. No panel proxy or original wall mesh blocks any aperture ray. **Negative control: the actual whole-building collision envelope blocks every one of the 450.**
- 1,456 exterior ray segments tested; 1,380 candidate proxy hits, every hit also intersects the original native opaque exterior mesh.
- Original physics shape objects/layers and glass/interior visibility preserved.
- Actual existing `WorldBudget.set_ranges` assigned 26 finite-range objects in the small house and 66 in the taller house; all four tested opaque wall shells received finite ranges (minimum 621.1298m). A persistent occluder can outlive its source visual in a distant view, so a permanently enabled proxy is unsafe even with correct geometric containment.

## Shared-world multi-camera eligibility prototype (QA-only)

An occluder shared by the World3D must be disabled if **any** active local or cinematic viewport could have the corresponding visual source hidden, outside its range, not drawn due to camera layers, or replaced. An any-seat/nearest-player test is unsafe for this type of occlusion (unlike decorative animation rest).

The fixture gate requires a *known complete* current active camera inventory. It checks owner visibility in tree, original mesh/material identity, opacity/displacement, no alternative HLOD visibility begin/dependency, no custom AABB, actual world/camera/viewport, actual layer mask, perspective frustum and every owner-box corner visible, no camera inside owner bounds, and distance strictly within the native full-alpha render range minus fade margin and another 5m. This is deliberately stricter than necessary: if any view looks away, it fails closed. It does not assume actual owner visibility from physics collision. Native root and two real SubViewports with shared World3D verify P2 leaving draw range, fade-edge refusal, restoration within safe range, cull mask exclusion, hidden ancestor, off-frustum, inside-wall, stale camera versus leased cinematic camera, far cinematic camera, restored near current camera, and mesh replacement. The gate is only a QA prototype and has not been proven at actual renderer draw time. Camera inventory completeness and same-frame camera cuts/interpolation/scene/layer/LOD/draw-order synchronization need a real rendered integration; do not use this as a blanket runtime optimization or claim it always provides a speedup. Do not globally enable based only on whichever player is closest.

## Reproduction / provenance

Run only after the normal game assets are available/imported. Native fixture used linked authored resource directories read-only, copied class/UID cache metadata and project configuration into an isolated scratch project with no main scene; dynamic factory loads after normal autoload readiness (as existing window QA does). No original project/cache edits, no full world, no runtime proxy attachment. On an ordinary isolated checkout, run:

```sh
godot --headless --fixed-fps 60 --path . -s tools/qa/opaque_panel_occlusion/opaque_panel_occlusion_qa.gd
```

Known recovered source blobs (Git SHA-1):

- architecture.gd `f861a8a6b5d442df884fe44653f9cbfa8eac8b89`
- visual/closed_room.gd `7c73b7b94aec86ad3037920fafcd5c33dd9e52bb`
- mats.gd `ac1a89743ffe89be4ed4889c1c677b8b954d7aca`
- world_budget.gd `162ecfb61fe31c2c45dbb362ae40031b03e5f50b`
- buildings/building_maker.gd `0a00e0c1142e577bd4178e8c5ee286c1937fec07`
- buildings/rock.gd `12d20de166894772278e2b328fab0cd285e6cba9`
- land/rocks.gd `155c0013c445c20a4ff6c93170eabe664e78b5fc`
- land/dress.gd `061285e9fe0d838c4ad1c207ee466e99839fee2d`
- land_cover.gd `ffcd1bf52d1c1e49331403c438299e72829a4322`
- shaders/land_rock.gdshader `f5298efaee70a4e2810d856048b808efd2548697`

Official exact Godot source: [occluder instance type/API](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/scene/3d/occluder_instance_3d.h) (VisualInstance3D, not the geometry owner's range control); [renderer visibility data position/range](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/servers/rendering/renderer_scene_cull.cpp) (uses transformed AABB center and range margins). This documents actual rationale; no runtime source patch designed for release.

Next gate after v0.5.1 packaging: choose a genuinely large always-drawn opaque wall or rock piece proven to have safe common interior across every visual LOD, static and not breakable. Alternatively couple panel occlusion activation to every live view with exact render-time readiness, prove aperture visibility in rendered split-screen and camera cut, then compare actual GPU/frame-times against the stock engine and check CPU occlusion raster cost. If no consistent gain or any false cull, leave stock terrain occlusion and existing near/far building HLOD unchanged.
