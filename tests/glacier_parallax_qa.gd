extends SceneTree
## SPIRES_LIVE is not required. GLACIER_LIVE=1 runs the production level too.

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, issue: String) -> bool:
	if not condition:
		push_error(issue)
		quit(1)
	return condition

func run() -> void:
	var photo = load("res://scripts/glacier_parallax.gd")
	var world := Node3D.new()
	root.add_child(world)
	if not check(photo.install(world, false) == null and world.get_child_count() == 0, "No-photo/mobile path creates scenery"):
		return
	var parallax: Node3D = photo.install(world)
	if not check(parallax and parallax.get_child_count() == 2 and photo.install(world) == parallax, "Missing or duplicate parallax"):
		return
	var camera := Camera3D.new()
	world.add_child(camera)
	var eye: Vector3 = photo.ANCHOR + Vector3.UP * 2.0
	var aim: Vector3 = eye + photo.FORWARD * 120.0
	camera.look_at_from_position(eye, aim)
	var start: Array[Vector2] = []
	for card: MeshInstance3D in parallax.get_children():
		var mat := card.material_override as ShaderMaterial
		var tex: Texture2D = mat.get_shader_parameter("ridge_image")
		var pixels := tex.get_image()
		if pixels.is_compressed():
			pixels.decompress()
		if not check(tex.get_size() == Vector2(1536,1024) and pixels.has_mipmaps()
				and pixels.get_pixel(768, 16).a < .02 and pixels.get_pixel(768, 520).a > .98
				and mat.shader.code.contains("CAMERA_POSITION_WORLD")
				and mat.shader.code.contains("cloud_a")
				and card.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Texture, base cloud, camera gate or shadows wrong"):
			return
		start.append(camera.unproject_position(card.global_position))
	camera.global_position += camera.global_basis.x * 5.0
	var farther := camera.unproject_position(parallax.get_child(0).global_position).distance_to(start[0])
	var nearer := camera.unproject_position(parallax.get_child(1).global_position).distance_to(start[1])
	if not check(nearer > farther * 1.18 and farther > 0.0 and parallax.find_children("*","CollisionObject3D",true,false).is_empty(), "Layers don't parallax independently or have acquired collision"):
		return
	print("GLACIER PHOTO PASS: alpha/mips, clouds, two depth planes ", nearer, " vs ", farther, " px; no collision")
	world.queue_free()
	await process_frame
	if OS.get_environment("GLACIER_LIVE") == "1":
		var game = load("res://scenes/main.tscn").instantiate()
		game.force_mobile_budget = true
		root.add_child(game)
		current_scene = game
		while game.pause == null or not game.is_processing():
			await process_frame
		var glacier: Node3D = game.find_child("GlacierOverlookParallax",true,false)
		var tarn: Node3D = game.find_child("EastGlacierTarn",true,false)
		if not check(glacier != null and glacier.get_child_count() == 2 and tarn != null and tarn.has_node("GlacierTarn"), "New horizon or original tarn absent from the live level"):
			return
		await physics_frame
		var space := root.get_world_3d().direct_space_state
		for chin: Vector3 in [Vector3(59.8,17.6,-6.1), Vector3(68.4,21.98,-5.9), photo.ANCHOR]:
			var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(chin+Vector3.UP*4,chin-Vector3.UP*4,1))
			if not check(not floor.is_empty(), "Glacier approach unsupported: "+str(chin)):
				return
		var near_card := glacier.get_node("NearSaentis") as MeshInstance3D
		var far_card := glacier.get_node("FarTitlis") as MeshInstance3D
		for card: MeshInstance3D in [near_card,far_card]:
			var head: Vector3 = card.global_position + Vector3.UP * (card.mesh.size.y * .10)
			var ray := PhysicsRayQueryParameters3D.create(eye,head,1)
			# The level perimeter is a non-rendered collider, not an optical obstruction.
			var ignore: Array[RID] = []
			for boundary in glacier.get_parent().get_children():
				if boundary is StaticBody3D and boundary.find_children("*","MeshInstance3D",true,false).is_empty():
					ignore.append(boundary.get_rid())
			ray.exclude = ignore
			var sight := space.intersect_ray(ray)
			if not check(sight.is_empty(), "Photographic skyline peak occluded by live terrain: "+card.name+" "+str(sight.get("position",""))):
				return
		print("GLACIER LIVE PASS: both skyline sightlines unobstructed, real tarn retained and three approach footholds supported")
		game.queue_free()
		await process_frame
	quit(0)
