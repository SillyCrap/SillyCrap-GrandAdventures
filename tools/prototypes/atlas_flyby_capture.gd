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
	var pl=game.call("player",1)
	var goat:CharacterBody3D=pl.pet
	var llama:CharacterBody3D=game.get("larry")
	var vp:SubViewport=pl.vp
	var cam:Camera3D=pl.cam.cam
	# Keep the existing viewport, haze and world effects. Select the output size
	# directly rather than allowing the menu's stretch container to override it.
	pl.view.stretch=false
	var capture_width:=clampi(int(OS.get_environment("ATLAS_CAPTURE_WIDTH")),720,2560)
	if OS.get_environment("ATLAS_CAPTURE_WIDTH").is_empty(): capture_width=1536
	vp.size=Vector2i(capture_width,roundi(float(capture_width)*.5625))
	var capture_which:=OS.get_cmdline_user_args()
	for view:Array in LOCATIONS:
		if not capture_which.is_empty() and not capture_which.has(view[0]):continue
		var target:Vector3=view[2]
		var at:Vector3=view[1]
		var toward:Vector3=(target-at).slide(Vector3.UP).normalized()
		stand(goat,at)
		stand(llama,at+toward.cross(Vector3.UP)*1.1+toward*.4)
		goat.set("facing",toward)
		llama.set("facing",toward)
		# Normal effects and actors remain alive. Use the existing player camera,
		# retaining its attached effects; stop only its controller for this still.
		pl.cam.set_process(false)
		pl.cam.set_physics_process(false)
		var side:=Vector3(-toward.z,0.,toward.x)
		var distance:=38.0 if view[0] in ["bee_cave","glacier_overlook"] else 54.0
		cam.global_position=goat.global_position-toward*distance+side*18.0+Vector3.UP*29.0
		cam.look_at(goat.global_position.lerp(target,.49)+Vector3.UP*5.2)
		cam.fov=61.0
		print("LIVE_CAPTURE ",view[0]," viewport ",vp.size)
		await RenderingServer.frame_post_draw
		var im:=vp.get_texture().get_image()
		print("LIVE_PLATE ",view[0]," ",im.get_size()," ",im.save_png(OS.get_environment("ATLAS_LIVE_DIR").path_join(view[0]+".png")))
	game.queue_free()
	await process_frame
	quit()
