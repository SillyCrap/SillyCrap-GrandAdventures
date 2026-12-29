extends SceneTree
## Compare the real game's outdoor light policy on the same crossing assets.
## The stage omits the whole map, NPCs and particles to isolate the light.
var out: String
var cam: Camera3D

class ProofStage extends Node3D:
	var snow_ground = null
	var town_ext = null


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(704,396)
	var main=load("res://scripts/main.gd").new()
	main._environment()
	var hud:=CanvasLayer.new()
	var weather=load("res://scripts/weather.gd").new().setup(main)
	weather.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(weather)
	main.weather=weather
	var day=load("res://scripts/day_cycle.gd").new().setup(main,hud)
	main.day=day
	var stage:=ProofStage.new()
	stage.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(stage)
	for ch in main.get_children():
		main.remove_child(ch)
		stage.add_child(ch)
	var grade=load("res://scripts/visual/daylight_grade.gd")
	var env: Environment=main.env
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	# (the foundry on the chasm's south bank, on its own ground)
	stage.add_child(load("res://scripts/world/canyon_land.gd").land().build())
	stage.add_child(load("res://scripts/world/canyon_place.gd").new().build(stage,false))
	cam=Camera3D.new()
	stage.add_child(cam)
	cam.current=true
	cam.fov=47.
	cam.look_at_from_position(Vector3(9.5,11.6,-109.5),Vector3(20.,12.2,-103.))
	day.t=.80
	weather.set_kind("clear")
	weather.apply(1.0)
	day._apply()
	grade.apply(env,weather.kind,weather.sunny,day.dusk(),1.0)
	main.sun.light_energy=weather.now()[4]*day.light
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=1.0
	env.ambient_light_energy=.60
	await shot("clear-before")
	grade.configure(env)
	day._apply()
	grade.apply(env,weather.kind,weather.sunny,day.dusk(),1.0)
	main.sun.light_energy=weather.now()[4]*day.light
	await shot("clear-after")
	weather.set_kind("blizzard")
	weather.apply(1.0)
	day._apply()
	grade.apply(env,weather.kind,weather.sunny,day.dusk(),1.0)
	main.sun.light_energy=weather.now()[4]*day.light
	await shot("whiteout-after")
	weather.set_kind("clear")
	weather.apply(1.0)
	day.t=.46
	day._apply()
	grade.apply(env,weather.kind,weather.sunny,day.dusk(),1.0)
	main.sun.light_energy=weather.now()[4]*day.light
	await shot("dusk-after")
	day.free()
	weather.free()
	hud.free()
	main.free()
	quit()


func shot(file: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(file+".png"))==OK)
	print("DAYLIGHT VIEW ",file)
