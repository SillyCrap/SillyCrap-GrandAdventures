extends SceneTree
## Cloud Dock clay captures: use Compatibility, --fixed-fps 60,
## a disposable XDG_DATA_HOME, and set SHOT_DIR to an existing folder.

func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	root.disable_3d = true
	RenderingServer.render_loop_enabled = true
	print("SUMMIT_SHOT building world")
	var game = load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	print("SUMMIT_SHOT world added")
	while not game.is_processing():
		await process_frame
	RenderingServer.render_loop_enabled = false
	print("SUMMIT_SHOT world ready")
	current_scene = game
	for i in 5:
		await physics_frame
	var saves = load("res://scripts/save_game.gd")
	saves.set_setting("render_scale",100)
	saves.set_setting("material_quality",1)
	saves.set_setting("texture_detail",1)
	saves.set_setting("shadow_quality",0)
	game.start(0)
	game.apply_graphics_settings()
	load("res://scripts/terrain.gd").land_material().set_shader_parameter("dock_clay_review", true)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color(0.61,0.595,0.575)
	clay.roughness = .94
	clay.cull_mode = BaseMaterial3D.CULL_DISABLED
	for n: MeshInstance3D in game.find_children("FracturedCantileverRock","MeshInstance3D",true,false):
		n.material_override = clay
	for n: MeshInstance3D in game.find_children("LedgeRibsBelowQuay","MeshInstance3D",true,false):
		n.material_override = clay
	for i in 3:
		await physics_frame
	var pl = game.player(1)
	var vp: SubViewport = pl.vp
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var goat: CharacterBody3D = game.stiffles
	var larry: CharacterBody3D = game.larry
	var positions := [Vector3(59.7,32.25,-65.0), Vector3(58.15,32.25,-64.15)]
	for i in 2:
		var pet: CharacterBody3D = [goat,larry][i]
		pet.global_position = positions[i]
		pet.velocity = Vector3.ZERO
		pet.set("forced",{"move":Vector3.ZERO})
		pet.set("facing",Vector3(0,0,-1))
	for j in 14:
		await physics_frame
	var base_cam: Camera3D = pl.cam.cam
	var cam := Camera3D.new()
	cam.name = "SummitSurvey"
	cam.environment = base_cam.environment
	cam.attributes = base_cam.attributes
	cam.cull_mask = base_cam.cull_mask
	cam.near = base_cam.near
	cam.far = minf(base_cam.far, 132.0)
	cam.fov = 58.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(cam)
	cam.top_level = true
	pl.view.stretch = false
	vp.size = Vector2i(800,450)
	vp.scaling_3d_scale = 0.75
	var shots := [
		[Vector3(65.8,34.8,-71.2),Vector3(123.0,53.0,-60.5),"Cloud Dock - fractured overhang trail.png"],
		[Vector3(58.4,43.8,-87.4),Vector3(95.0,42.0,-63.6),"Cloud Dock - fractured overhang across ravine.png"]
	]
	for shot: Array in shots:
		var pose := Transform3D(Basis.IDENTITY,shot[0]).looking_at(shot[1])
		var orient := func():
			cam.global_transform = pose
			cam.reset_physics_interpolation()
			cam.make_current()
			RenderingServer.camera_set_transform(cam.get_camera_rid(),pose)
		orient.call()
		RenderingServer.frame_pre_draw.connect(orient)
		RenderingServer.render_loop_enabled = true
		print("SUMMIT_SHOT draw ",shot[2])
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		RenderingServer.frame_pre_draw.disconnect(orient)
		RenderingServer.render_loop_enabled = false
		var im := vp.get_texture().get_image()
		var saved := im.save_png(OS.get_environment("SHOT_DIR").path_join(shot[2]))
		print("SUMMIT_CAPTURE ",shot[2]," ",im.get_size()," ",saved," characters=",goat.global_position,larry.global_position)
		if saved != OK:
			quit(2)
			return
	game.queue_free()
	await process_frame
	quit(0)
