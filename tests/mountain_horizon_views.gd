extends SceneTree
## Cropped production location builders, using the live game environment.
## Make large review images without loading unrelated towns and NPCs.
const GRADE := preload("res://scripts/visual/daylight_grade.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(3840,2160)
	var game=load("res://scripts/main.gd").new()
	game._environment()
	var stage:=Node3D.new()
	root.add_child(stage)
	for node in game.get_children():
		game.remove_child(node)
		stage.add_child(node)
	var hud:=CanvasLayer.new()
	var weather=load("res://scripts/weather.gd").new().setup(game)
	weather.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(weather)
	game.weather=weather
	var day=load("res://scripts/day_cycle.gd").new().setup(game,hud)
	game.day=day
	var cam:=Camera3D.new()
	cam.fov=51.0
	stage.add_child(cam)
	cam.current=true
	var level=load("res://scripts/level.gd").new()
	level._materials()
	level.snow_ground=load("res://scripts/snow_ground.gd").new()
	level.add_child(level.snow_ground)
	stage.add_child(level)
	var town=load("res://scripts/town_ext.gd").new()
	town.level=level
	level.add_child(town)
	town._street()
	town._skyline()
	var field=load("res://scripts/terrain.gd").new()
	field.floors=[[-20.,-14.,20.,64.,0.]]
	field.noise=FastNoiseLite.new()
	field.noise.seed=9
	field.noise.frequency=.018
	field.noise.fractal_octaves=4
	load("res://scripts/river.gd").levels(field._raw_height)
	stage.add_child(field)
	await views(game,cam,"Lantern lookout",Vector3(-8.,9.0,69.),Vector3(-1.,2.8,197.),args[0])
	level.queue_free()
	await process_frame
	# Use the same cropped terrain sampling as the glacier material proof.
	var crop=load("res://tests/glacier_finish_views.gd").new()
	crop.sample(field,Rect2(58.,-37.,67.,60.))
	crop.free()
	stage.add_child(load("res://scripts/glacier_tarn.gd").new().build(field))
	await views(game,cam,"Glacier overlook",Vector3(74.1,43.8,4.3),Vector3(130.,43.0,-68.),args[0])
	day.free()
	hud.free()
	game.free()
	quit()

func views(game: Node, cam: Camera3D, location: String, eye: Vector3, at: Vector3, out: String) -> void:
	cam.look_at_from_position(eye,at)
	for shot in [["Day",.002],["Dusk",.50]]:
		game.weather.set_kind("clear")
		game.weather.apply(1.0)
		game.day._cloud_cover=-1.0
		game.day.t=shot[1]
		game.day._apply()
		GRADE.apply(game.env,"clear",0.0,game.day.dusk(),1.0)
		game.sun.light_energy=game.weather.now()[4]*game.day.light
		for frame in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var frame_image:=root.get_texture().get_image()
		assert(frame_image.get_width()==3840)
		assert(frame_image.save_png(out.path_join(location+" - "+shot[0]+".png"))==OK)
		print("MOUNTAIN SKY VIEW: ", location, " · ", shot[0], " · ", frame_image.get_size())
