extends SceneTree
## Isolated photo/camera test; cloud_dock_parallax_qa.gd checks live walking.

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, reason: String) -> bool:
	if not condition:
		push_error(reason)
		quit(1)
	return condition

func run() -> void:
	var ranges = load("res://scripts/cloud_dock_range.gd")
	var level := Node3D.new()
	root.add_child(level)
	var geometry: Node3D = ranges.install(level)
	var cards := level.get_node_or_null("CloudDockImageParallax")
	if not check(geometry.get_child_count() == 3 and cards != null and cards.get_child_count() == 3, "Expect three photos and three backup meshes"):
		return
	var camera := Camera3D.new()
	level.add_child(camera)
	camera.look_at_from_position(Vector3(58.4,43.8,-87.4),Vector3(167.,46.,-42.))
	var before: Dictionary = {}
	for child in cards.get_children():
		var card := child as MeshInstance3D
		var m := card.material_override as ShaderMaterial
		var tex := m.get_shader_parameter("ridge_image") as Texture2D
		var pixels := tex.get_image()
		if pixels.is_compressed():
			pixels.decompress()
		if not check(tex.resource_path.ends_with("Photo.webp") and pixels.has_mipmaps()
				and pixels.get_size() == Vector2i(1536,1024)
				and pixels.get_pixel(768,10).a < .02
				and pixels.get_pixel(768,800).a > .98
				and card.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				and m.shader.code.contains("bank_a")
				and m.shader.code.contains("dock_blend(CAMERA_POSITION_WORLD)"),
				"Photo import, transparent sky, cloud pass, or camera gate failed for " + str(card.name)):
			return
		var fallback: MeshInstance3D = geometry.get_node(NodePath(card.name))
		if not check(fallback.material_override.get_shader_parameter("has_card"),"Fallback cannot hand off " + str(card.name)):
			return
		before[card.name] = camera.unproject_position(card.global_position)
	camera.global_position += camera.global_basis.x * 8.
	var near := cards.get_node("NearRavine") as MeshInstance3D
	var far := cards.get_node("FarWest") as MeshInstance3D
	var near_delta: float = camera.unproject_position(near.global_position).distance_to(before[near.name])
	var far_delta: float = camera.unproject_position(far.global_position).distance_to(before[far.name])
	if not check(near_delta > far_delta * 1.2 and far_delta > 0.,"Layer parallax not differentiated"):
		return
	var vanilla := Node3D.new()
	root.add_child(vanilla)
	var mobile: Node3D = ranges.install(vanilla,false)
	if not check(mobile.get_child_count() == 3 and vanilla.get_node_or_null("CloudDockImageParallax") == null
			and level.find_children("*","CollisionObject3D",true,false).is_empty(),
			"Fallback path loaded photos or scenery acquired collision"):
		return
	print("CLOUD DOCK PHOTO PASS: three mipped photo/cloud layers, 8m pan %.2f/%.2f px, desktop only, fallback remains"%[near_delta,far_delta])
	quit()
