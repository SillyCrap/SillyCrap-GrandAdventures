# Larry's separate scarf and cloth

The red wrap and its original inward-facing lining are a distinct mesh named
`LarryDetachedScarf`. The body is no longer used as the visible scarf. The
cut is closed by a re-sewn, skinned fur surface; the new fur color and normal
detail are sampled from Larry's original light coat. The existing face,
harness, trim, body proportions and animations remain attached to the
original model. The scarf's original red texture and fringe UVs are retained.

The collar follows the neck and chest. Both hanging panels have their own
pinned cloth particles with stretch, shear and bend constraints; the mobile
panels solve against simple neck/chest collision shapes. The detailed scarf
mesh follows the solved cage on the GPU, not a per-frame CPU copy of every
render vertex. Each seat owns its own simulation state. Large teleports or
camera-style snaps reset only that avatar's cloth. The solver charts the original
mesh in authored units and reapplies the import scale for rendered motion. This is visual, not a new
collider or a change to Larry's movement or abilities.

The live Pet uses the separate mesh when present and disables the baked-scarf
spring for that model. The old model path is only a fallback when inspecting
an import without the new mesh.

To reproduce the geometry, take `assets/models/larry.glb` from commit
`56adbc688ab1fe7ec1f8d3cfc4308e3bca59a87c` and run
`python tools/rig/rebuild_larry_scarf.py SOURCE.glb OUTPUT.glb`. The tool uses
NumPy, SciPy and Pillow. It keeps the original cloth artwork, removes the
matching faces from the skinned body, and adds the constrained fur patch as a
separate material surface on that body. The breastcollar's two leather UV
islands are explicitly excluded from that cut: dark-red texels at the
overlap had been mistaken for scarf, opening a white break in the leather
during the walk. The protected faces retain their original body skin weights,
material and UVs; the girth, saddle packs and buckles are unchanged.

Native verification:
- `tests/larry_scarf_qa.gd`: five independently simulated copies of the
  actual asset, pinned collar, body contact, stretch bound, and one isolated
  warp. Surface indices, UVs, lining tint and tangent orientation survive
  transfer to the scarf skeleton.
- `tests/larry_gait_qa.gd`: playable walk, run, butt-scoot, glide and
  a scarf reset after moving the player.
- `tests/larry_shoulder_qa.gd`: original body shoulder and calf tests still pass.
  The independent cloth skeleton is not part of the foreleg audit.

These are Godot native checks, not a device frame-rate measurement.
