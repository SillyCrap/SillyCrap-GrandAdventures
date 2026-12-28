# Spires material sweep — Walter's penguin districts and the covered bridge

Main baseline 586d47d4f7a781db4fc2d135e86c4144eac1adbb. Actual source blobs:
`scripts/penguin_town_first_pass.gd` 583afb5eb506c17d1edda4f5b460231a43c47db8;
`scripts/visual/spires_gorge.gd` df8af5e7a03612d9bf80c37d545200f960ce4ed7.
Current shared Mats (ac1a89743ffe89be4ed4889c1c677b8b954d7aca) already has
Claude's regional material work, including photo powder on the covered bridge,
market architecture, Jade stone, and terrain tread finishes. No edit to Mats,
no universal replacement or deletion of old assets, no collision/geometry code.

Two conspicuous missed surfaces from the actual native three-district builder:

- Original 31 white roof snow shells used a naked StandardMaterial3D tint.
  The adjacent covered bridge already uses Mats.world_powder_shell(). Reuse
  that actual local photograph-derived color, normal, and roughness set,
  preserving the authored cool blue-white tint and roof dimensions exactly.
  Private red-lacquer material for 175 existing painted timber instances now
  binds the original painted timber normal, world-scale projection and restrained
  weathered roughness. Shared Mats.lacquer() remains unchanged.
- Original greenstone gorge and bridge pier shader used the genuine headwall
  atlas color and hand-painted facies, but no normal sample. Bind the exact
  matching headwall relief map; reconstruct tangent frame from the existing
  projected coordinates and view-space position derivatives (the original
  faceted meshes have no UV tangents). Preserve original rock color, UV
  projection/scale, cut-stone seam pattern, roughness and all source geometry.
  Existing vertex-masked white cliff snow caps now sample the same powder color
  and normal as roofs. Powder sampling is gated on existing snow, no global
  effect; diffuse normal strength .88 stone, .54 bridge foundation, softer snow;
  fades subpixel normal relief. No extra geometry, lights, shadow passes or
  material-per-instance creation. Three authored greenstone batches contain
  19,320 triangles; four actual covered bridge foundation instances reuse the
  same shader variant.

The following actual source texture blobs were read at baseline and matched
byte-for-byte to the local copies:
- assets/shared/world_detail/snow_02_color.webp e62723fb2ad74106efe83f208663c6481b57c06a
- assets/shared/world_detail/snow_02_normal.webp 54bdc8888ff11f49db0d80cba26092180bd97a9e
- assets/shared/world_detail/snow_02_roughness.webp 55efe1ad12ac931dce5a0ff7fc8f9a4e20215d60
- assets/textures/cloud_dock_stone/headwall_albedo.webp 6c791a57412b69780d243d3463c04802c3cc6f98
- assets/textures/cloud_dock_stone/headwall_relief.webp 9bebfc4fd89a2d9578b07bfb3153f397750b44dd
- assets/textures/painted/timber_n.png 19f4561af4ae878b6d429a953dd6b2791b063fb0

Actual Godot 4.8 Compatibility native A/B: **32/32**, 376 exact geometry/material-
independent shape/transform/label fingerprints, 331 original collision shapes
and 36 render batches unchanged. Original gallery floor ray identical. Each
of three districts verified real resource paths, private red material, actual
cliff normal and cap color/normal, covered bridge cut-stone material; handheld
switch rendered same source and retained fingerprints. Same camera images:
roof A/B 163,862 pixels with mean channel difference >5 (148,836 >10);
close cliff A/B 68,899 pixels >5 (65,118 >10). Actual normal-only off/on, fixed
textured cliff camera, 4,694 pixels >5 (1,334 >10), modest relief under dark
local light rather than exaggerated noise. Actual bridge A/B 5,996 pixels >5.
The very angular underlying authored cliff geometry is deliberately unchanged.

Repeat with tools/qa/build_spires_material_review.py, which constructs a separate
native fixture using before scripts from the exact baseline and current working
tree sources. It includes all actual original district, gorge and bridge
builders and actual Strata.ledge implementation, actual current Mats and maps;
uses original local Spires grade with a constant pregrade only for foundation
height in this compact fixture, not full HighMountain or unrelated Pet/NPC
simulation. All visual measurements are native llvmpipe software-rendered,
not a Windows/Android GPU performance measurement or full-world playtest.
Original authored map placement, outside terrain, residents, real travel,
campaign and release are not certified here. No new assets or removed assets.
