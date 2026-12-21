extends SceneTree
## Isolated native render: the real entrance shaft builder, at two
## fixed player-height views. No imported source images or post-processing.
var camera: Camera3D
var output: String


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=args[0]
	seed(49)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(640,360)
	var lighting = load("res://scripts/subterranean_lighting.gd")
	var mats=load("res://scripts/mats.gd")
	var mine = load("res://scripts/jade_mine.gd").new()
	var hub=load("res://scripts/jade_mine_hub.gd").new()
	mine._rock=hub.hall_material()
	hub.free()
	mine._dirt=mats.jade_mine_tread()
	mine._jade=mats.jadeite().duplicate()
	mine._jade.uv1_triplanar=true
	mine._jade.uv1_scale=Vector3.ONE*.68
	mine._jade.emission_energy_multiplier*=.56
	mine._jade.rim=.36
	mine._host=ShaderMaterial.new()
	mine._host.shader=Shader.new()
	mine._host.shader.code=mine.LODE_STONE
	mine._shaft()
	var geometry: Array[Node]=mine.find_children("*","GeometryInstance3D",true,false)
	var old_layers: Array[int]=[]
	for part in geometry:
		old_layers.append(part.layers)
	mine.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(mine)
	var new_layers: Array[int]=[]
	for part in geometry:
		new_layers.append(part.layers)

	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32.,-72.,0.)
	sun.light_color=Color(1.,.875,.755)
	sun.light_energy=1.10
	sun.light_cull_mask &= ~2
	root.add_child(sun)
	var outside:=Environment.new()
	outside.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky.sky_material=sky_mat
	outside.sky=sky
	outside.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	outside.ambient_light_energy=.45
	outside.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	outside.tonemap_exposure=.85
	outside.tonemap_white=6.0
	var world:=WorldEnvironment.new()
	world.environment=outside
	root.add_child(world)
	camera=Camera3D.new()
	camera.current=true
	camera.fov=60.
	camera.far=140.
	root.add_child(camera)
	var baseline:=outside.duplicate() as Environment
	baseline.ambient_light_energy=.45*.46
	for i in geometry.size():
		geometry[i].layers=old_layers[i]
	var blue: Array[Node] = mine.find_children("ShaftJadeBounce*", "OmniLight3D",true,false)
	var lamps: Array[Node] = mine.find_children("ShaftPathLantern", "OmniLight3D",true,false)
	assert(blue.size()==5 and lamps.size()==4)
	for lamp in blue: lamp.visible=false
	for lamp in lamps:
		lamp.omni_range=4.6
		lamp.light_energy=.96
	camera.environment=baseline
	await shots("before")
	for lamp in blue: lamp.visible=true
	for lamp in lamps:
		lamp.omni_range=6.7
		lamp.light_energy=1.16
	for i in geometry.size():
		geometry[i].layers=new_layers[i]
	var under:=outside.duplicate() as Environment
	under.ambient_light_source=Environment.AMBIENT_SOURCE_BG
	under.ambient_light_energy=.34
	under.ambient_light_color=Color("#d2dbea")
	camera.environment=under.duplicate() as Environment
	lighting.apply(camera.environment,under,1.,1.,0.)
	await shots("after")
	quit()


func shots(pass_name: String) -> void:
	await shot("shaft-"+pass_name,Vector3(-38.4,-202.8,-64.7),Vector3(-40.21,-202.15,-86.))
	await shot("shaft-deeper-"+pass_name,Vector3(-42.2,-202.6,-85.8),Vector3(-39.26,-202.1,-98.))


func shot(name_: String, eye: Vector3, target: Vector3) -> void:
	camera.look_at_from_position(eye,target)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output.path_join(name_+".png"))==OK)
	print("MINE LIGHT SHOT ",name_)
