extends RefCounted
## Prefer the imported UV-preserving triangle tiers for the two skinned hero
## bodies. Neither the near geometry nor any face/glove meshes are rebuilt.
const TUNING := {
	"stiffles": Vector2(.85,.42),
	"larry": Vector2(.19,.41),
}
static var _finishes: Dictionary = {}


static func apply(model: Node3D, key: String) -> void:
	if not TUNING.has(key):
		return
	var tune: Vector2 = TUNING[key]
	for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		# Embedded face/lid/glove meshes are rigid attachments. Keep their
		# exact defaults; at distance the main body is where the cost sits.
		if node.skin == null or node.mesh == null:
			continue
		for surface in node.mesh.get_surface_count():
			var base := node.get_active_material(surface) as BaseMaterial3D
			var textured := base != null and base.normal_enabled and base.normal_texture != null
			if not textured:
				continue
			node.lod_bias=tune.x
			# A shallow normal-map boost recovers fur and cloth relief without
			# changing color textures, UVs, skin influences or close silhouette.
			if not _finishes.has(base):
				var m := base.duplicate() as BaseMaterial3D
				m.normal_scale=tune.y
				m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				_finishes[base]=m
			node.set_surface_override_material(surface,_finishes[base])


## Register the coat after tinting, so a second player's private colors keep
## their own material and still switch detail live with the other view.
static func attach_coat_detail(model: Node3D, key: String) -> void:
	if key != "stiffles" and key != "larry":
		return
	var path := "res://assets/textures/quality/%s_directional_coat_normal.png" % key
	var tiers := PackedStringArray(["", path])
	var quality: int = SaveGame.get_setting("texture_detail")
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if node.skin == null or node.mesh == null:
			continue
		for surface in node.mesh.get_surface_count():
			var base := node.get_active_material(surface) as BaseMaterial3D
			if base == null or not base.normal_enabled or base.normal_texture == null:
				continue
			var finish := base.duplicate() as BaseMaterial3D
			GameGraphics.register_texture_detail(finish, &"normal_texture", base.normal_texture, tiers, quality)
			node.set_surface_override_material(surface, finish)
