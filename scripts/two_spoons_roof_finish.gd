extends RefCounted
## The station sits on the warm eastern Honey Bog approach. This is the same
## local roof treatment used by HoneyBog._bog_tiles(false), not the alpine
## pagoda preset. Preserve the rebuilt physical barrel tiles and authored fascia.
const ROOFS := ["RebuiltConcaveRoofDeck","RebuiltCurvedBarrelTileRows","RebuiltCurvedEaveCapsAndRidge"]

static func apply(shop: Node3D) -> int:
	var tint := Color(0.21,0.33,0.32)
	var painted := Mats.painted("tiles")
	var finish: Material
	if painted:
		finish = Mats.snowy(painted,0.68,0.17,Color(tint.r/0.55,tint.g/0.55,tint.b/0.55),true,0.55,0.85)
	else:
		finish = Mats.snowy(Mats.tile_texture(tint),1.33,0.22,Color.WHITE,true,0.57,0.82)
	# The physical tile rows already provide curvature and relief. A private
	# material copy retains the local shader's color and snow settings,
	# while removing redundant parallax/strong duplicate relief.
	var physical := finish.duplicate() as ShaderMaterial
	physical.set_shader_parameter("parallax",0.0)
	physical.set_shader_parameter("bump",0.25)
	var changed := 0
	for mesh_name: String in ROOFS:
		var roof := shop.find_child(mesh_name,true,false) as MeshInstance3D
		if roof == null:
			continue
		roof.material_override = physical
		changed += 1
	return changed
