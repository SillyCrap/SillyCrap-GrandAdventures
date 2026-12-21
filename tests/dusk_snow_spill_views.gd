extends SceneTree
## A real Cookshop and hanging lantern under the same low sun, before/after
## local light spill. No particle blizzard, outdoor landscape or NPCs loaded.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(640,360)
	var main=load("res://scripts/main.gd").new()
	main._environment()
	main.env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	var hud:=CanvasLayer.new()
	var day=load("res://scripts/day_cycle.gd").new().setup(main,hud)
	main.day=day
	day.t=.5
	day._apply()
	load("res://scripts/visual/daylight_grade.gd").apply(main.env,"snow",0.,day.dusk(),1.)
	main.sun.light_energy=1.05*day.light
	var stage:=Node3D.new()
	root.add_child(stage)
	for child in main.get_children():
		main.remove_child(child)
		stage.add_child(child)
	var turf:=MeshInstance3D.new()
	var slab:=BoxMesh.new()
	slab.size=Vector3(32,1.,29)
	slab.material=load("res://scripts/mats.gd").world_powder_shell()
	turf.mesh=slab
	turf.position=Vector3(0,-.5,2)
	stage.add_child(turf)
	var house: Node3D=load("res://scripts/town_ext.gd").market_house(6.0,"Cookshop",false)
	stage.add_child(house)
	var l=load("res://scripts/props/lantern.gd").new().build(Vector3(2.65,4.70,4.85),.5,true)
	l.process_mode=Node.PROCESS_MODE_DISABLED
	l.lamp.light_color=Color("#ffc58c")
	var light=load("res://scripts/visual/dusk_spill.gd")
	light.tag(l.lamp,.94,2.6,6.65)
	stage.add_child(l)
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.fov=52.
	cam.look_at_from_position(Vector3(6.8,3.0,10.7),Vector3(.0,1.0,2.45))
	cam.current=true
	light.apply(self,0.)
	await save(args[0].path_join("dusk-before.png"))
	light.apply(self,1.)
	await save(args[0].path_join("dusk-after.png"))
	day.free()
	hud.free()
	main.free()
	quit()


func save(path: String) -> void:
	for frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path)==OK)
	print("DUSK VIEW ",path)
