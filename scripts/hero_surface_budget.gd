extends RefCounted
## Surface zero on each hero's original skinned body uses the groom atlas.
## Several other skinned meshes use the same base material (eyes, tongue,
## bell). Larry's second body surface has a separate neck patch and UV layout.
const BODIES := {
	"carl": "Meshy_AI_Carl_the_Champion_Cow_20261215_texture",
	"stiffles": "Meshy_AI_Goofy_Goat_with_Bell_20261214_texture",
	"larry": "Meshy_AI_Llama_Squad_Adventurer_20261214_texture",
}
const TUNING := {
	"carl": Vector2(1.0, .38),
	"stiffles": Vector2(.85, .42),
	"larry": Vector2(.19, .41),
}


## Called after seat tinting. Keep one private finish per actor and let the
## resource loader share its textures. No static material cache pins a hero
## after its last seat leaves.
static func apply(model: Node3D, key: String) -> void:
	if not BODIES.has(key):
		return
	var body := model.find_child(BODIES[key], true, false) as MeshInstance3D
	if body == null or body.skin == null or body.mesh == null or body.mesh.get_surface_count() == 0:
		return
	var base := body.get_active_material(0) as BaseMaterial3D
	if base == null or not base.normal_enabled or base.normal_texture == null:
		return
	var folder := "res://assets/models/folk/" if key == "carl" else "res://assets/models/"
	if base.normal_texture.resource_path != folder + "%s_%s_0_character_normal.png" % [key, key]:
		return
	var tune: Vector2 = TUNING[key]
	body.lod_bias = tune.x
	var finish := base.duplicate() as BaseMaterial3D
	finish.normal_scale = tune.y
	finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var path := "res://assets/textures/quality/%s_directional_coat_normal.png" % key
	var quality: int = SaveGame.get_setting("texture_detail")
	GameGraphics.register_texture_detail(finish, &"normal_texture", base.normal_texture,
		PackedStringArray(["", path]), quality)
	body.set_surface_override_material(0, finish)
