extends SceneTree

const SITE := Vector2(-162.0,-40.0)
const Station := preload("./honey_patrol_station.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.disable_3d = true
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene = game
	for k in 4: await physics_frame
	var saves = load("res://scripts/save_game.gd")
	saves.set_setting("render_scale",100)
	saves.set_setting("material_quality",1)
	saves.set_setting("shadow_quality",0)
	game.call("start",0)
	game.call("apply_graphics_settings")
	var level: Node3D = game.get("level")
	var station := Station.new()
	station.name = "HoneyPatrolStationPrototype"
	station.patrol_loop_preview = true
	station.imported_station_path = "res://Station.glb"
	level.add_child(station)
	station.global_position = Vector3(SITE.x,-31.15,SITE.y)
	station.rotation.y = PI * 0.5
	var ground = level.get("terrain")
	station.get_node("SnowPatrolLoop").terrain_sampler = Callable(ground,"ground_y")
	var lo := INF
	var hi := -INF
	for x in [-3.0,-1.5,0.0,1.5,3.0]:
		for z in [-1.7,0.0,1.7,2.8]:
			var y: float = ground.ground_y(SITE.x+z,SITE.y-x)
			lo = minf(lo,y)
			hi = maxf(hi,y)
			print("SITE_FLOOR ",Vector2(x,z)," y=",y)
	print("STATION_FLOORS ",lo,"..",hi)
	var trail := [Vector2(-139,-34),Vector2(-147.7,-35),Vector2(-152,-41.5),Vector2(-154,-47)]
	var clearance := INF
	for i in trail.size()-1:
		for n in 21:
			var delta: Vector2 = trail[i].lerp(trail[i+1],n/20.0)-SITE
			var p := Vector2(-delta.y,delta.x)
			var body_dist := p.distance_to(p.clamp(Vector2(-3.18,-2.1),Vector2(3.2,2.71)))
			var pump_dist := p.distance_to(p.clamp(Vector2(-0.74,2.16),Vector2(0.91,2.90)))
			var wagon_dist := p.distance_to(p.clamp(Vector2(2.30,0.64),Vector2(3.60,2.97)))
			clearance = minf(clearance,minf(body_dist,minf(pump_dist,wagon_dist)))
	print("TRAIL_CENTER_MIN_CLEARANCE=",clearance)
	if OS.has_feature("headless") or DisplayServer.get_name()=="headless":
		quit(0 if clearance > 2.3 else 2)
		return
	var pl = game.call("player",1)
	var vp: SubViewport = pl.vp
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pl.view.stretch = false
	vp.size = Vector2i(900,506)
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	pl.cam.set_process(false)
	pl.cam.set_physics_process(false)
	var key := DirectionalLight3D.new()
	key.name = "PreviewOvercastFill"
	key.rotation_degrees = Vector3(-67,-33,0)
	key.light_color = Color("#e8efff")
	key.light_energy = 0.44
	level.add_child(key)
	var camera := Camera3D.new()
	var old: Camera3D = pl.cam.cam
	camera.environment = old.environment
	camera.attributes = old.attributes
	camera.cull_mask = old.cull_mask
	camera.near = 0.14
	camera.far = 76.0
	camera.fov = 56.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(camera)
	var eye := Vector3(-151.10,-27.55,-36.1)
	var aim := Vector3(-159.55,-29.55,-40.45)
	camera.global_transform = Transform3D(Basis.IDENTITY,eye).looking_at(aim)
	camera.make_current()
	camera.reset_physics_interpolation()
	RenderingServer.camera_set_transform(camera.get_camera_rid(),camera.global_transform)
	for vis in game.find_children("*","GeometryInstance3D",true,false):
		var bounds: AABB = vis.global_transform * vis.get_aabb()
		if eye.clamp(bounds.position,bounds.end).distance_to(eye) > 85.0: vis.hide()
	for i in 318: await process_frame
	print("VIEW_BEAT=",station.get_node("SnowPatrolLoop").beat)
	vp.disable_3d = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var snap := vp.get_texture().get_image()
	var err := snap.save_png(OS.get_environment("SHOT_PATH"))
	print("STATION_CAPTURE=",err," SIZE=",snap.get_size())
	quit(err)
