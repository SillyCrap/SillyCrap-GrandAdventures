# Wind-Bell Fortress surfaces

The 914 dressed wall blocks now share a stone scan and relief map in their
original instanced draw. The wall cores and the snow on the battlements
use separate surfaces so the seams read as mortar rather than more stone.
The cloth banners use wool color, roughness and normal maps, preserving the
pinned upper edge and wind motion. Their cords use the existing twisted-rope
map. The windwheel canvas uses Local triplanar coordinates so the weave
moves with the sails rather than sliding through them.

The mesh positions, entrance, route, solid walls, green gate roof and its
snow cap are unmodified. This adds no geometry or new imported textures.

`tests/windbell_hoofway_qa.gd` checks actual scene materials and all 67
supported hoofway centers. `tests/windbell_material_views.gd` captures the
real fortress builder on cropped mountain terrain in Godot Compatibility.
Not a handset or Forward+ performance test.
