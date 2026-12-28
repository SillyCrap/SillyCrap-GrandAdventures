# Hall of Mirrors — second visual pass

Separate review candidate based on the committed first playable Hall. This
stage does not change the campaign site, recipe, portal API, puzzle logic,
collision or physical route; it updates only artwork, material mapping and
visual batches.

## Reuse existing art before inventing substitutes

The owner explicitly asked to use the existing art library. We reviewed
`docs/asset-scan-handoff.md` and native source inventory. Existing production
assets referenced directly from this scene include:

- Claude's authored Honey Bog cave rock `assets/models/bog/cave_rock.res`:
  original 46,000 source triangles per mesh, re-centered from authored terrain
  coordinates, no vertex edits. Lantern overhang
  `assets/models/lantern/overhang.res`: 34,000 source triangles each, fitted
  into the far visual walls and cave ceiling where they don't affect routes.
- Existing stone base, dressed wall block and stone bridge geometry
  (`assets/models/kit/{base_stone,wall_stone,bridge_stone}.glb`), original donor
  source retained and used as physical-looking ornamental plinths, masonry
  facade blocks and under-deck structural geometry. No donor collision
  overrides or walk support replacements. Original curved dock/cliff gate
  roof art and boulders retained.
- Existing authentic photographic Poly Haven Rock Face headwall color and
  packed relief, and the real project cliff-atlas stone-only footing color
  and normal: `assets/textures/cloud_dock_stone/`. Packed headwall data
  is decoded exactly as documented in its SOURCES.md (R/G normal XY,
  reconstructed positive normal Z, B linear roughness), never misused as
  an RGB normal map. Existing native plank albedo/normal in
  `assets/textures/painted/` for wooden bridge surfaces and timber facade.

All donor bytes match the recovered current-runtime manifest; originals stay
unmodified and are not duplicated in the proposed repository changes.
The source asset manifest lists exact SHA256 for each referenced dependency.
The candidate does not claim the larger original 4K/8K photographic master
downloads are newly integrated.

## Hall-specific new original art

The reference isn't a generic stone dungeon: optical shrine architecture,
gold and violet light, suspended bridges, jade, deep warm brass and cool
mineral walls. The scene gains original modeled curled dragon relief on
both mirror faces, individually curved tails, crest horns, whiskers, claw
relief and embossed medallion trim. The stone shelves are layered broken
rock beneath their existing collision top, dressed chamfered irregular
pavers and jade bridge blocks; timber bridges gain real chain-link rails.
Authentic roofs are surrounded by fitted blockwork, individual arch
voussoirs, geometric carved plaques, timber fascia, lanterns with distinct
warm/red/purple color and hanging tassels. Existing cave guardian statues
remain stylized original sculpts. The ravine uses interlaced moving gold and
violet mineral shader streaks and local, tapering wispy actual mesh ribbons,
not a whole-room flat diffuse fog.

## Performance and QA

Original first Hall remains frozen. Second isolated native Godot 4.8 pass:
48/48 gameplay/mesh-batch checks, same 83.525m continuous input-driven
route; 256-state exhaustive optics check again reports the sole correct
solution [3,1,1,1]. Native collision fingerprints both original and revised:
90 collision shapes, SHA256
`cfc568b9a0c6af48a9e77e90d2c93d2b854cd5e42a4195953b27ac7692cc1967`
over type, shape dimensions, initial transform, collision layers and masks.

The additional art preserves original borrowed source mesh triangles and
procedural geometry. Spatial material/format batching (8m tiles for static
meshes, local group per rotating mirror and door/tool) reduces actual mesh
instances 5,196 → 376, and preserves all **1,616,812** authored triangles in
the isolated scene before dynamic beams. Small chain loops use an appropriate
12×6 torus, independent of the high-segment hero mirrors. This is not a
draw-call, bandwidth, FPS, memory or device benchmark. The full-detail
candidate is heavier than the first Hall; actual mobile/Steam Deck profiling
and derived art LOD/instance reuse may be needed before release, preserving
the original donor masters.

Native GLTFDocument export succeeded with actual solved scene geometry, then
Blender reevaluated the same geometry with a framing camera, dark and warm
cool review lighting, analogous triplanar projection on the same source
maps, and review shader translations for the otherwise nonportable
ravine/wisps. No broader fog volume was added. This is an offline
geometry/material look review, not a Godot frame or gameplay video.
Actual delivery remains contingent on final combined review and real game
scene tests.


Final art review also reran the previously verified integrated Hall portal
fixture on a separate copied project, **81/81** checks including actual
ENet admitted remote seat 2, owner-only receipt, physical walk, early exit,
fall recovery and exact surface checkpoint return. Input manifest:
`HALL_ART_PORTAL_REVIEW_INPUT_MANIFEST.json`. Final artwork lowers the
rendered support bed beneath the new chamfer pavers without changing their
original native support BoxShape3D dimensions or transforms; actual paver
normals near floor are 25,488 up-facing, zero down-facing. Both original
and revised collision hashes still match.

Final Hall source script SHA256:
`0ae51dd75207d59212ee4c9625ae5ba9478491a7f828c4156d08959e4e0efc3a`.
Scene file SHA256:
`cc11859b863fd90fbc034ebc6da819d359a44c93565db628ce8cd90a0c417bd9`.


Final actual exported-geometry review image was inspected: the carved
stone paver seams and warm timber deck are visible, the jade deck reads
separately, the relief mirrors visibly reflect the art lights, and
warm/cool temple and ravine colors are distinct. Remaining visual gaps
against the supplied concept: the cavern still needs sculpted close-view
flowstone/rough walls in additional pockets, the ravine's animated material
is stylized, guardian poses and true dragon details are not yet as
ornate as the reference, and theatrical shafts depend on native renderer
and camera. No claim of final cinematic equivalence.
