extends SceneTree
## godot --headless --fixed-fps 60 --script tests/spires_parallax_qa.gd

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, issue: String) -> bool:
	if not ok:
		push_error(issue)
		quit(1)
	return ok

func run() -> void:
	var ranges = load("res://scripts/spires_parallax.gd")
	var level := Node3D.new()
	root.add_child(level)
	if not check(ranges.install(level,false)==null and level.get_child_count()==0,"Disabled/mobile fallback loaded image geometry"):
		return
	var cards: Node3D = ranges.install(level)
	if not check(cards and cards.get_child_count()==2,"Two imported Spires cards not installed"):
		return
	var first := cards.get_node("FarNeedles") as MeshInstance3D
	var second := cards.get_node("NearNeedles") as MeshInstance3D
	for layer in [first,second]:
		var mat := layer.material_override as ShaderMaterial
		var image: Texture2D = mat.get_shader_parameter("ridge_image")
		var pixels := image.get_image()
		if pixels.is_compressed():
			pixels.decompress()
		if not check(image.resource_path.ends_with("RidgePhoto.webp")
				and pixels.get_pixel(768, 3).a < 0.02
				and pixels.get_pixel(768, 470).a > .98, "Photographic ridge lost its sky alpha / opaque rock"):
			return
		if not check(layer.mesh is QuadMesh and layer.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				and image.get_size()==Vector2(1536,1024) and image.get_image().has_mipmaps()
				and mat.shader.code.contains("CAMERA_POSITION_WORLD")
				and mat.shader.code.contains("float cloud_a"),"Missing quality image, per-camera gate, or hard geometry exclusion"):
			return
	if not check(cards.find_children("*","CollisionObject3D",true,false).is_empty(),"Parallax cannot affect collision"):
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(ranges.ANCHOR,ranges.ANCHOR + ranges.FORWARD*350.0)
	var far_before := camera.unproject_position(first.global_position)
	var near_before := camera.unproject_position(second.global_position)
	camera.global_position += camera.global_basis.x*8.0
	var far_shift := camera.unproject_position(first.global_position).distance_to(far_before)
	var near_shift := camera.unproject_position(second.global_position).distance_to(near_before)
	if not check(far_shift > 0.0 and near_shift > far_shift * 1.20, "Near and far skyline layers don't move independently"):
		return
	print("SPIRES PARALLAX PASS: two mipped depth planes; 8m pan gives ",near_shift," near vs ",far_shift," far pixels; no collision")
	level.queue_free()
	camera.queue_free()
	await process_frame
	if OS.get_environment("SPIRES_LIVE")=="1":
		var game = load("res://scenes/main.tscn").instantiate()
		game.force_mobile_budget = true
		root.add_child(game)
		current_scene = game
		while game.pause == null or not game.is_processing():
			await process_frame
		var scenery: Node = game.find_child("SpiresSkylineParallax",true,false)
		var rock: Node = game.find_child("HighMountain",true,false)
		if not check(scenery and scenery.get_child_count()==2 and rock and rock.has_node("Land"),"Scenery isn't loaded beside the live high mountain"):
			return
		var space := root.get_world_3d().direct_space_state
		for anchor: Vector3 in [Vector3(-8,104,-576),Vector3(55,105,-594),Vector3(118,106,-612)]:
			var ray := PhysicsRayQueryParameters3D.create(anchor+Vector3.UP*4.,anchor-Vector3.UP*3.,1)
			if not check(not space.intersect_ray(ray).is_empty(),"No existing solid ground at Spires anchor "+str(anchor)):
				return
		print("SPIRES LIVE SCENERY PASS: two cards present alongside the original mountain; all three anchor floors supported")
		game.queue_free()
		await process_frame
	quit()
