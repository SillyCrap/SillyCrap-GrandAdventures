extends SceneTree
const LOCATIONS := [
	["honey_bog",Vector3(-161.,-31.,-78.),Vector3(-178.,-30.,-100.)],
	["lantern_town",Vector3(8.5,.1,9.0),Vector3(-3.,4.,-5.)],
	["jade_valley",Vector3(-121.,-31.9,-64.),Vector3(-111.,-29.,-74.)],
	["bee_cave",Vector3(-176.1,-29.4,-126.7),Vector3(-181.,-28.5,-135.)],
	["cloud_dock",Vector3(58.,32.05,-60.),Vector3(63.,33.5,-70.)],
	["wind_bell",Vector3(-72.,79.0,-486.0),Vector3(-68.,83.,-493.)],
	["bears_peak",Vector3(1.,192.,-919.),Vector3(1.,198.,-930.)],
	["mount_gloom",Vector3(-210.,172.,-900.),Vector3(-213.,183.,-917.)],
	["glacier_overlook",Vector3(75.6,25.1,-2.7),Vector3(84.,27.,-14.)],
	["monastery",Vector3(-75.,148.,-757.),Vector3(-76.,151.,-773.)],
	["alfs_plateau",Vector3(197.,115.53,-633.5),Vector3(199.,117.,-642.)],
	["jade_mine",Vector3(-174.,160.,-800.),Vector3(-180.,163.,-806.)],
]
func _initialize()->void: call_deferred("run")

func stand(p:CharacterBody3D,where:Vector3)->void:
	var q:=PhysicsRayQueryParameters3D.create(where+Vector3.UP*1.4,where-Vector3.UP*2.6)
	q.collision_mask=1
	var h:=p.get_world_3d().direct_space_state.intersect_ray(q)
	p.global_position=(h.position if not h.is_empty() else where)+Vector3.UP*.04
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})

func run()->void:
	var output_dir := OS.get_environment("ATLAS_LIVE_DIR")
	if not output_dir.is_absolute_path() or DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		push_error("Set ATLAS_LIVE_DIR to a writable absolute path.")
		quit(2)
		return
	var capture_which := OS.get_cmdline_user_args()
	var valid_ids: Array[String] = []
	for preset: Array in LOCATIONS:
		valid_ids.append(preset[0])
	for id: String in capture_which:
		if not valid_ids.has(id):
			push_error("Unknown survey location: %s. Valid IDs: %s" % [id, ", ".join(valid_ids)])
			quit(2)
			return
	var capture_failed := false
	root.disable_3d=true # allow loading/2D only; the player viewport renders 3D unchanged
	var game:Node=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene=game
	for i in 5:await physics_frame
	var saves=load("res://scripts/save_game.gd")
	saves.set_setting("render_scale",100)
	saves.set_setting("material_quality",2)
	saves.set_setting("texture_detail",2)
	saves.set_setting("shadow_quality",2)
	game.call("start",0)
	game.call("apply_graphics_settings")
	# Let the menu-to-game transition finish before posing the camera.
	await process_frame
	await physics_frame
	var pl=game.call("player",1)
	var goat:CharacterBody3D=pl.pet
	var llama:CharacterBody3D=game.get("larry")
	var vp:SubViewport=pl.vp
	var gameplay_cam:Camera3D=pl.cam.cam
	var cam:=Camera3D.new()
	cam.name="AtlasSurveyCamera"
	cam.environment=gameplay_cam.environment
	cam.attributes=gameplay_cam.attributes
	cam.cull_mask=gameplay_cam.cull_mask
	cam.near=gameplay_cam.near
	cam.far=gameplay_cam.far
	cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(cam)
	cam.make_current()
	await process_frame
	# Keep the existing viewport, haze and world effects. Select the output size
	# directly rather than allowing the menu's stretch container to override it.
	pl.view.stretch=false
	var capture_width:=clampi(int(OS.get_environment("ATLAS_CAPTURE_WIDTH")),720,2560)
	if OS.get_environment("ATLAS_CAPTURE_WIDTH").is_empty(): capture_width=1536
	vp.size=Vector2i(capture_width,roundi(float(capture_width)*.5625))
	for view:Array in LOCATIONS:
		if not capture_which.is_empty() and not capture_which.has(view[0]):continue
		var target:Vector3=view[2]
		var at:Vector3=view[1]
		var toward:Vector3=(target-at).slide(Vector3.UP).normalized()
		stand(goat,at)
		stand(llama,at+toward.cross(Vector3.UP)*1.1+toward*.4)
		goat.set("facing",toward)
		llama.set("facing",toward)
		# Retain the normal world, player viewport and effects. A dedicated camera
		# keeps the gameplay camera's controller from overwriting the survey shot.
		pl.cam.set_process(false)
		pl.cam.set_physics_process(false)
		var side:=Vector3(-toward.z,0.,toward.x)
		var distance:=38.0 if view[0] in ["bee_cave","glacier_overlook"] else 54.0
		var eye:=at-toward*distance+side*18.0+Vector3.UP*29.0
		var pose:=Transform3D(Basis.IDENTITY,eye).looking_at(at.lerp(target,.49)+Vector3.UP*5.2)
		cam.top_level=true
		var set_pose:=func():
			cam.global_transform=pose
			cam.fov=61.0
			cam.reset_physics_interpolation()
			cam.make_current()
			RenderingServer.camera_set_transform(cam.get_camera_rid(),pose)
		set_pose.call()
		RenderingServer.frame_pre_draw.connect(set_pose)
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		print("CAMERA ", cam.global_position, " actual ",vp.get_camera_3d().global_position)
		print("LIVE_CAPTURE ",view[0]," viewport ",vp.size)
		for frame in 3:
			await process_frame
			set_pose.call()
			await RenderingServer.frame_post_draw
		print("DRAW_CAMERA ",vp.get_camera_3d().name," ",vp.get_camera_3d().global_position)
		RenderingServer.frame_pre_draw.disconnect(set_pose)
		var im:=vp.get_texture().get_image()
		var out_path: String = output_dir.path_join(str(view[0]) + ".png")
		if im == null or im.is_empty() or im.get_size() != vp.size or im.save_png(out_path) != OK:
			push_error("Could not save the survey frame: " + out_path)
			capture_failed = true
		else:
			print("LIVE_PLATE ", view[0], " ", im.get_size(), " ", out_path)
	game.queue_free()
	await process_frame
	quit(1 if capture_failed else 0)
