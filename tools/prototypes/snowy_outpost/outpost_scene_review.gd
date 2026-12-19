extends SceneTree
const Blockout=preload("./outpost_blockout.gd")
func _initialize()->void:run.call_deferred()
func run()->void:
	root.disable_3d=true
	var game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	for k in 5: await physics_frame
	game.start(1)
	for k in 5: await physics_frame
	var level:Node3D=game.level
	var land=level.high
	var town:=Blockout.new()
	town.name="EastCoastChineseSnowTownStudy"
	level.add_child(town)
	var s:=Blockout.Site
	town.global_position=Vector3(s.x,land.land_face_y(s.x,s.y),s.y)
	town.build(Callable(land,"land_face_y"))
	print("OUTPOST visual kit houses=",town.find_children("TimberHome*","Node3D",false,false).size()," sign=",is_instance_valid(town.get_node_or_null("CrossingSign_NoCrosswalk")))
	if DisplayServer.get_name()=="headless":
		quit(0 if town.find_children("TimberHome*","Node3D",false,false).size()==4 else 1)
		return
	var pl=game.player(1)
	var vp:SubViewport=pl.vp
	vp.disable_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	pl.view.stretch=false
	vp.size=Vector2i(960,540)
	vp.msaa_3d=Viewport.MSAA_2X
	pl.cam.set_process(false)
	pl.cam.set_physics_process(false)
	var camera:=Camera3D.new()
	var old:Camera3D=pl.cam.cam
	camera.environment=old.environment
	camera.attributes=old.attributes
	camera.cull_mask=old.cull_mask
	camera.near=0.15
	camera.far=105.0
	camera.fov=51.0
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(camera)
	var base:=town.global_position
	var eye:=base+Vector3(12,6.5,14.5)
	camera.global_transform=Transform3D(Basis.IDENTITY,eye).looking_at(base+Vector3(0,1.0,-0.45))
	camera.make_current()
	RenderingServer.camera_set_transform(camera.get_camera_rid(),camera.global_transform)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-52,-22,0)
	light.light_energy=0.58
	light.light_color=Color("#e5eefe")
	level.add_child(light)
	for mesh in game.find_children("*","GeometryInstance3D",true,false):
		var b: AABB=mesh.global_transform*mesh.get_aabb()
		if eye.clamp(b.position,b.end).distance_to(eye)>115:mesh.hide()
	vp.disable_3d=false
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var im:=vp.get_texture().get_image()
	var err:=im.save_png(OS.get_environment("SHOT_PATH"))
	print("OUTPOST_SHOT ",err," ",im.get_size())
	quit(err)
