@tool
extends EditorScenePostImport
## Splitting a Blender pack gives each GLB its own copy of the same atlas.
## Point the imported scenes at one copy, before they ever reach the game.
## Keep each mesh's material, normals, roughness and sampler settings intact.
const ATLASES := [
	"boulders_Meshy_AI_Snowbound_Village_Terrain_Set_20261216_texture.jpg",
	"hand_cart_k_town_market.jpg",
	"bamboo_k_sunny_garden.jpg",
	"cook_pot_k_signs_camping.jpg",
	"bell_post_k_docks.jpg",
	"cliff_stairs_k_cliff_gorge.jpg",
	"pavilion_k_sunny_side_town.jpg",
	"platform_wood_Meshy_AI_Snowbound_Pagoda_Builder_Set_20261216_texture.jpg",
	"wash_tub_k_snowbound_arena.jpg",
	"cave_mushrooms_k_bee_cave.jpg",
]


func _post_import(scene: Node) -> Object:
	for instance: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if not instance.mesh:
			continue
		for i in instance.mesh.get_surface_count():
			var mat := instance.mesh.surface_get_material(i) as BaseMaterial3D
			if mat and mat.albedo_texture:
				_share_if_identical(mat)
	return scene


func _share_if_identical(mat: BaseMaterial3D) -> void:
	var original := mat.albedo_texture.resource_path
	if not original.ends_with(".jpg") or not FileAccess.file_exists(original):
		return
	# A later hand-painted variant must keep its own artwork. Compare the
	# actual sources at import, never texture pixels on the render thread.
	var content := FileAccess.get_sha256(original)
	if content.is_empty():
		return
	for name: String in ATLASES:
		var path := original.get_base_dir().path_join(name)
		if original == path:
			return
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != content:
			continue
		if ResourceLoader.exists(path, "Texture2D"):
			var shared := ResourceLoader.load(path, "Texture2D") as Texture2D
			if shared and shared.get_size() == mat.albedo_texture.get_size() and shared.has_mipmaps() == mat.albedo_texture.has_mipmaps():
				mat.albedo_texture = shared
		return
