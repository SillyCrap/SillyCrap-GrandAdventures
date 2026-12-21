extends SceneTree
## Render the production crossing builders at fixed player-height views.
## Optional second argument selects a copy of the pre-change landmark script.
var out: String
var cam: Camera3D

class ProofStage extends Node3D:
	var snow_ground = null

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	var material_build: Script=load(args[1]) if args.size()>1 else load("res://scripts/public_chasm_landmarks.gd")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(768,432)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#9faec2")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color=Color("#d6e5fb")
	sky.environment.ambient_light_energy=.70
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-34,-40,0)
	sun.light_color=Color("#fff1d9")
	sun.light_energy=1.10
	sun.shadow_enabled=false
	root.add_child(sun)
	var level:=ProofStage.new()
	# Neutral ground in this fixture, not an alternate in-game terrain.
	for z: float in [-105.,-134.]:
		var ground:=MeshInstance3D.new()
		var slab:=BoxMesh.new()
		slab.size=Vector3(24.,2.,18. if z<-120. else 14.)
		slab.material=load("res://scripts/mats.gd").world_powder_shell()
		ground.mesh=slab
		ground.position=Vector3(0,7.40,z)
		level.add_child(ground)
	level.add_child(load("res://scripts/props/rope_bridge.gd").new().build(Vector3(-7,8.42,-111.9),Vector3(-7,8.42,-125.1),.35))
	material_build.install(level)
	level.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(level)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	await shot("lodge",Vector3(-5.37,10.44,-108.04),Vector3(-10.03,9.85,-110.2),49.)
	await shot("tower",Vector3(.80,13.32,-110.96),Vector3(-3.38,13.46,-118.17),51.)
	await shot("north-bank",Vector3(-4.90,10.28,-131.42),Vector3(-9.5,10.54,-129.0),57.)
	if args.size()==1:
		# Same color, geometry, lighting and camera. Only disable normals.
		var finishes=load("res://scripts/chasm_survey_finishes.gd")
		for kind in ["planks","joinery","tile","lime","russet_wool","teal_wool","footing","paper"]:
			var m: Material=finishes.get_finish(kind)
			if m is ShaderMaterial:
				m.set_shader_parameter("bump",0.0)
			elif m is StandardMaterial3D:
				m.normal_enabled=false
		await shot("lodge-normals-off",Vector3(-5.37,10.44,-108.04),Vector3(-10.03,9.85,-110.2),49.)
	quit()


func shot(file: String, eye: Vector3, target: Vector3, fov: float) -> void:
	cam.fov=fov
	cam.look_at_from_position(eye,target)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(file+".png"))==OK)
	print("CHASM_SHOT ",file," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
