# Photographic vista texture residency

`scripts/photo_vista_residency.gd` is a level-scoped, desktop-only optional
manager. It changes no camera, terrain, route, or physics. The original
sky and 3D scenery continue to be the allowed fallback.

1. Keep a vista's existing camera visibility shader. Build its card nodes
   with no textures, then register its cards and ordered paths with the
   manager. Supply two 3D volumes around every camera position where the
   shader can produce a photo: a larger enter volume so loading starts
   before visibility, and a still-larger keep volume.
2. Register each local player's `SubViewport` when the game creates it.
   The manager samples the viewport's actual current camera (not the
   ordinary follow-camera), handles simultaneous local views independently,
   and drops weak references when a viewport leaves.
3. In photo and optional fallback shaders, multiply the original photo
   weight by `uniform float photo_residency = 1.` and preserve the existing
   `has_card` switch. This keeps the legacy eager/offline render path
   available. The manager sets both sides to zero until the entire set
   is loaded, then fades them together over 0.4 seconds. A camera that
   arrives instantly still sees the existing 3D sky first.
4. On exit from the keep volume, wait 1.75 seconds before releasing the
   complete set. A still-near split viewport keeps its own textures resident.
   One broker job per path shares duplicates across simultaneously resident
   sets. Requests abandoned while loading are collected on completion;
   never use the blocking get while a load is in progress.

The deterministic QA uses real imported WebP resources and two SubViewports.
Run `godot --headless --path . --script tests/photo_vista_residency_qa.gd`
with the Spires and Glacier textures imported. It tests prefetch, no
partially visible pair, matched fade, independent viewports, temporarily
different current camera, hysteresis, release of unique and shared texture
resources, cancelled demand during a native request, freed region, and
re-entry. `WeakRef` proves the Godot Texture2D object is released after
the last owner; it is **not** a direct graphics-driver VRAM measurement.

Keep the one manager alive for the gameplay level lifetime. Scene
replacement during a still-outstanding ResourceLoader request is not
yet covered; tested leave/re-entry is movement within the live level.
