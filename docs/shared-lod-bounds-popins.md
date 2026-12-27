# Shared LOD bounds: missing objects near Stump Home

Owner v0.5.5 Android playtest, Dec 26 23:00 CST: the honey pot was floating and its yard table was invisible; multiple other objects had similar pop-ins. The same rendering system must work for Windows, Steam Deck/Linux and Android. This is a source fix, no new package.

## Found gap

The starting yard is one authored paired building mesh, not a missing table asset. Both detailed and plain variants already have table planks at the original honey socket: native triangle ray intersection hits height 0.8313 m in both; the pot socket is 0.8463 m. Native collision stays at the table.

Godot measures a visibility range from the mesh's world AABB center. Near and far models differing in geometry can have different centers even when they share an origin and have equal range cutoffs. In the actual authored yard, desktop cutoff 36 m, mobile 14.4 m. Native bounds and 47,607 nearby camera sample positions reveal 677 old gaps in mobile (472 within 12 m of the pot) and 1,715 in desktop. The corrected shared local AABB makes the two position-dependent thresholds agree: zero gaps in both. There is no geometry/texture replacement, raised draw-distance budget, extra physics body, or loss of ordinary occlusion. The union can be a small conservative enlargement of the original frustum bound.

## Common implementation

- Ordinary buildings and custom assemblies (yard, house, furniture and dock pieces) use a common conservative mesh AABB, also applied to a separate plain shadow mesh when present.
- Both terrain LODs, Honey Bog cave rock and Lantern tavern overhang use shared local bounds. Flat meshes get 1mm conservative padding, collision remains the original detailed face array.
- Scatter near/plain/speck pairs and streamed visual proxies use the same exact original transform/mesh-union bounds; reuse the source stream's already calculated row bounds, not an additional terrain/collision dependency. Lawn, wayside stones and farm rows compute once from the original 20-float instance buffer; no material duplication or quality reduction. MultiMesh and GeometryInstance custom bounds agree; don't depend on a lazy render-server AABB.
- Floating harbour terrain blocks are paired by actual overlapping regions (near and far exports are differently ordered), not blindly by index. Crumbs use the corresponding original pair. Mobile retains its original single-LOD profile.
- Genuine hard switches can still visibly change detail, but no double absence from unequal LOD centers. Further fade/preload tuning for genuinely late loading is separate; no blanket alpha transparency or longer render radius was added.

## Verification

Official Godot 4.8 native isolated fixture: `tests/lod_shared_bounds_qa.gd`, desktop 74/74 and LIGHT_WORLD GL compatibility 77/77. Real yard native near/far triangle contact and physics support, standard building pair, actual pine source buffers and native shape count, flat terrain collision face identity, 22 authored sky rock pairs shared. Lawn interest 17/17 each. Older selective scatter fixture fails on both unchanged baseline and candidate due obsolete fixture land/schema; the authoring-cache fixtures require native inputs not present in this isolated checkout. Physical device pixels/fps and full current package caches not claimed; let the owner test next combined build. New script identity requires regenerating packaged land/building cache certificates for any later release.
