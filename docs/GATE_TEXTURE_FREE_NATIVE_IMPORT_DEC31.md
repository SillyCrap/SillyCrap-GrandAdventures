# Remove unused gate PBR uploads before production mount (2026-12-31)

The original gate materials contain three shared 4096x4096 textures.
Every production owner immediately uses GateStone.dress() to replace the
named baked material with the actual triplanar mountain stone. The original
textures were measured uploading before this replacement, then released.
There is no reason to bring these maps into live gameplay.

The two existing native packed imports run a scoped EditorScenePostImport
that removes only those texture references, retaining the material name
GateStone already recognises. The original .gltf, .bin, PNG and PNG importer
settings remain byte-identical. Author-facing raw glTF remains unchanged.
No scene transform, geometry, UV, LOD, game collision, quest or shader
change. No duplicate packed geometry.

Dragon and Weaver recesses deliberately use GLTFDocument rather than
compressed PackedScene geometry because their original raw array/triangle
order differs from editor imports. They require exact original lower
courses and original collision. A small geometry-only JSON descriptor
retains the same original compact binary, mesh/accessor/buffer data, node
transform and recognised material name, removing only image references.
The helper uses direct append_from_buffer on that raw descriptor; missing
or unparseable derived data falls back to the original source path. Three
export include filters explicitly preserve the same exact original binary
and 1564-byte descriptor, with no broad export changes.

## Actual proof
- Godot 4.8 / RTX 4090 Compatibility Windows, scoped 960x640 native render.
  Original both gates raw texture delta 201,326,589 bytes, now zero.
  Production stone delta remains exactly 22,544,864 bytes. Peak within the
  scoped immediate mount/dress path drops by about 170.5 MiB to the
  existing stone allocation; unused raw upload avoided entirely (~192 MiB).
- Production dressed render byte-identical to original, zero changed
  channels. Both native packed imports exactly match original transform,
  vertex/normal/UV/index arrays, triangle faces and bounds.
- Raw GLTFDocument geometry-only import exactly matches original raw
  transform, arrays, faces and bounds. Both actual recess build functions
  passed original 220/220 lower footing positions, 4,901 triangle course,
  six/four dressed gate mesh instances and native concave collision shape.
- Explicit source raw fallback was exercised during initial base-path
  correction; original geometry still built and dressed.
- Disposable minimal native Windows export-pack proof using exact same
  include filters: export exit0 and isolated pack boot exit0; JSON 1564 bytes,
  original BIN 7,998,760 bytes, 121,913 vertices, 97,636 triangles,
  exact recognized material and null baked texture. This is a narrow
  resource packaging proof, not a game build or release.
- Original packed scenes each roughly 4.65/5.90 MB unchanged size; no large
  duplicate import. If raw compact BIN was previously omitted from PCK,
  package growth is at most ~7.63 MiB plus descriptor; original image
  settings stay lossless (compression alternative rejected: +35.3 MiB).
- No physical phone test, no initial-home memory claim; this addresses
  the transient dungeon gate mount path.

Reproduce by saving copies of the original imported .scn before reimport,
named dot-gate-texture-qa/{compact,hidden}_paifang.baseline.scn in a
disposable project. Run tests/dot_gate_texturefree_native_qa.gd after
import with renderer and output folder DOT_GATE_QA_OUT; custom user-data
folder must end GA-Dot-20261231-QA. Compare live-gate.png to original
native gate capture from the original import. The package fixture can
be attached to a simple Node scene inside an isolated tiny Godot project
with the same exact derived JSON and original BIN path and export presets,
then use --export-pack Windows and --main-pack to verify raw resources.
