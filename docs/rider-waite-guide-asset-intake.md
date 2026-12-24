# Rider–Waite guide asset intake — native originals, first stage

**Status:** native model intake verified; scene placement, articulated rigs and character animation pending. Both are non-playable Rider–Waite dimensional researchers requested by the owner, not a generic model replacement and not Tarot boss characters. They provide information about alternate-dimension beasts. The Medusa Tarot key/activation sequence and beast sealing/capture progression are distinct systems; this import changes neither.

## Authentic sources and stable identities

| Stable asset ID | Source archive exactly as provided | Source archive SHA-256 | Original geometry |
|---|---|---|---|
| `professor_chan_temporal_molter` — Professor Chan the Temporal Molter (“Doc”) | `Professor Chan the Temporal Molter_Meshy_AI_2026-12-23_135898.obj` (ZIP archive containing original OBJ, MTL, PNG) | `cc98c98a8b6fde5c5b17a663aae7aa3202219687c408e9c3acbd427d47ec81b1` | 1,337,265 vertices / 2,675,002 original triangles |
| `marty_mcfly_temporal_drifter` — Marty McFly the Temporal Drifter (“Marty”) | `Marty McFly the Temporal Drifter_Meshy_AI_2026-12-23_f6ad84.obj` (ZIP archive containing original OBJ, MTL, PNG) | `bf8c877def96c67ba4e973652dde3a5bd5ef98a50e52696a9fdfbb9605bfd543` | 961,751 vertices / 1,923,814 original triangles |

The original owner-provided archives and full unmodified OBJ/MTL/PNG masters remain authoritative and are preserved separately from these runtime derivatives. Both original archives contain exactly one textured sculpt, not authored armature, skin or animation. The imported models retain the actual source costume, features and pose: Professor Chan's four arms, instruments, scroll, two long wings, antennae and accessories; Marty's four separately shaped wings, insect eyes, hands, red vest and shoes. No substitute geometry or fabricated surface textures.

## Runtime assets

- `assets/models/folk/professor_chan_temporal_molter.gltf`
- `assets/models/folk/marty_mcfly_temporal_drifter.gltf`
- Each scene has its own labeled position, normal, index and UV buffer files and a dedicated original albedo PNG. These are ordinary external glTF resources; no custom chunk assembly is required. GLTF node/mesh/material names and asset metadata use the unique stable ID. Both derivatives are aligned at the feet and scaled to 1 metre in their local bounds for the game's existing height convention.
- Blender 4.3.2 directly imported each full, untouched OBJ. A controlled collapse modifier produces 180,000 original-derived triangles each (Professor: 89,764 derivative vertices; Marty: 89,844). UV seams expand Godot's native render arrays to Professor 155,713 and Marty 149,581 vertices. Exact original 2048 × 2048 albedo remains lossless; native import uses mipmaps. Texture bytes match source SHA-256: Professor `752951b147b27577e336bf1a075ce36ea9ddf593e1090ea33665135a37d1b591`; Marty `1a605d4f2d329eb539689e7e45b1c1309d35884917e3d369768e5dccf8c8628f`.

## Verified

Fresh Godot 4.8 import in isolated project, native texture size and feet/height bounds, 180,000 indexed triangles per asset. Positions, normals, UV coordinates, face indices, AABBs and decoded texture pixels were exactly equal between the native original-derived GLB reference and the external glTF. Both external scenes rendered in Godot OpenGL Compatibility (actual Mesa llvmpipe) and matched the native reference render pixels exactly. Four-angle Blender previews and native Godot renders were visually reviewed. No runtime animation, skeleton or world-route result is asserted.

## Integration and anatomy checklist (pending, not complete)

- [ ] Professor: anatomy-specific four shoulder/elbow/wrist/claw chains; independent antennae and folded wings; head/neck, abdomen, knees/hocks/toes, coat/tails and original hand-held instruments/scroll contact. Do not bind this model as a standard human biped. Test actual deformation and visual contact.
- [ ] Marty: four distinct wing roots independent of both arms; shoulders/elbows/wrists, hands and digits, head/neck, knees/feet, clothes and accessories. Fit a true weighted rest rig; test restrained idle poses before any walk or fidget. Do not label a generic bounce as a skeletal animation.
- [ ] Add them as two exact named guide NPCs (stable IDs above) in the accessible ground-floor LowerCourt of Rider–Waite, not at Medusa's shrine. Proposed sites in the actual estate plan are at local `(-6,0,-8)` and `(6,0,-8)`, respectively, clear of main entry/stairs/court props; these are candidate points until a native assembled-world route validates them. Append after existing named NPCs to preserve network indices; use exact .gltf paths (no stock fallback), nonblocking collision and role-specific idle/interaction. No placement has been added in this asset-stage commit.
- [ ] Preserve their owner-defined information-guide role. Do not invent capture-device mechanics or alter Medusa's Tarot quest activation / seal chain without approved design. Actual game scene test should walk both heroes up the existing grand entrance and to both guides, verify distinct original mesh and speech, then return. Physical device tests and assembled Main verification remain pending.
