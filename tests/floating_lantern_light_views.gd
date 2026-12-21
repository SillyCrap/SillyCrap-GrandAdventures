extends SceneTree
## Matched Game/Compatibility render of the real sky lantern and its snow spill.
## Ground and camera are a controlled local fixture, not the whole town.
var out: String

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(640,360)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#6e617a")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_sky_contribution=0.
	sky.environment.ambient_light_color=Color("#c3c8e9")
	sky.environment.ambient_light_energy=.25
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-7.,-83.,0.)
	sun.light_color=Color("#ffae68")
	sun.light_energy=.42
	root.add_child(sun)
	var base:=StaticBody3D.new()
	base.position.y=-.5
	var solid:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(28,1,32)
	solid.shape=box
	base.add_child(solid)
	var ground:=MeshInstance3D.new()
	var slab:=BoxMesh.new()
	slab.size=box.size
	slab.material=load("res://scripts/mats.gd").world_powder_shell()
	ground.mesh=slab
	base.add_child(ground)
	root.add_child(base)
	var house: Node3D=load("res://scripts/town_ext.gd").market_house(6.0,"Cookshop",false)
	house.position=Vector3(-4,0,-5.6)
	root.add_child(house)
	var pack=load("res://scripts/props/sky_lanterns.gd").new().build(Vector3.ZERO,1).with_near_spill()
	pack.set_process(false)
	root.add_child(pack)
	var anchor: Node3D=pack.lanterns[0][0]
	anchor.position=Vector3(1.4,1.65,.3)
	pack._sync_mesh(0,anchor)
	var pool=pack.get_node("FloatingLanternLightPool")
	pool.set_physics_process(false)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=51.
	cam.look_at_from_position(Vector3(6.7,3.12,12.),Vector3(-.8,2.27,-1.7))
	cam.current=true
	await shot("emissive-only")
	await physics_frame
	pool._refresh(PackedVector3Array([cam.global_position]))
	pool._update(1.0,3.)
	assert(pool._lamps[0].visible)
	await shot("local-snow-spill")
	anchor.position+=Vector3(2.55,.22,-1.15)
	pack._sync_mesh(0,anchor)
	pool._update(1.0,3.)
	await shot("pool-follows-the-lantern")
	anchor.position.y=4.0
	pack._sync_mesh(0,anchor)
	pool._update(1.0,3.)
	assert(not pool._lamps[0].visible)
	await shot("above-spill-height")
	quit()


func shot(file: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(file+".png"))==OK)
	print("FLOATING LIGHT VIEW ",file)
