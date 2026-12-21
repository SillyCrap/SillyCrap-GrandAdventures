extends SceneTree
## Native exterior render from the real Alf's Plateau sightline, with the
## actual eastern terrain, scenic cities, cloud sea and production cards.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.size=Vector2i(2560,1440)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var game=load("res://scripts/main.gd").new()
	game._environment()
	var level:=Node3D.new()
	root.add_child(level)
	for child in game.get_children():
		game.remove_child(child)
		level.add_child(child)
	var hud:=CanvasLayer.new()
	var day=load("res://scripts/day_cycle.gd").new().setup(game,hud)
	game.day=day
	var weather=load("res://scripts/weather.gd").new().setup(game)
	game.weather=weather
	weather.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(weather)
	var vista=load("res://scripts/eastern_vale_vista.gd").new().build()
	vista._cloud_turtle.set_process(false)
	vista._game=game
	level.add_child(vista)
	var photos: Node3D=vista.add_fold_cards(level,false)
	var ridges: Node3D=load("res://scripts/alf_east_parallax.gd").install(level)
	assert(ridges and ridges.get_child_count()==2)
	assert(photos.get_child_count()==4)
	var cam:=Camera3D.new()
	cam.fov=35.
	level.add_child(cam)
	cam.make_current()
	var center: Vector3=photos.get_child(0).position.lerp(photos.get_child(1).position,.52)
	cam.look_at_from_position(vista.TURTLE_VIEW,center+Vector3.UP*39.)
	for shot in [["Daylight",0.018],["Sunset",.5]]:
		weather.set_kind("clear")
		weather.apply(1.0)
		day._cloud_cover=-1.0
		day.t=shot[1]
		day._apply()
		game.sun.light_energy=weather.now()[4]*day.light
		vista._weather_timer=0.
		vista._process(0.0)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image.get_width()>=2400 and image.save_png(args[0].path_join("Eastern folds - "+shot[0]+".png"))==OK)
		print("EASTERN FOLDS VIEW: ",shot[0], " ",image.get_size())
	# Four quarter-turns from the same lookout verify the sky does not
	# stop where the 2D town cards stop. The terrain doesn't rotate.
	day.t=.018
	day._apply()
	for angle in 4:
		var a := float(angle)*PI*.5
		cam.fov=61.
		cam.look_at_from_position(vista.TURTLE_VIEW,
			vista.TURTLE_VIEW+Vector3(sin(a),.11,-cos(a))*180.0)
		for frame in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var compass:=root.get_texture().get_image()
		assert(compass.save_jpg(args[0].path_join("Horizon "+["North","East","South","West"][angle]+".jpg"),.90)==OK)
		print("MOUNTAIN COMPASS VIEW: ",angle," · ",compass.get_size())
	day.free()
	hud.free()
	game.free()
	quit()
