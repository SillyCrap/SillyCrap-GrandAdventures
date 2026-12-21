extends SceneTree
## Native Compatibility views of the actual Glacier builders on cropped terrain.
## This is a material preview, not a full-map or gameplay capture.
class FixtureHost extends Node:
	var force_mobile_budget := true

var out: String
var cam: Camera3D


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[0]
	seed(91)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(832,468)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#92aabb")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_sky_contribution=0.
	sky.environment.ambient_light_color=Color("#c8d7e6")
	sky.environment.ambient_light_energy=.55
	sky.environment.fog_enabled=true
	sky.environment.fog_density=.011
	sky.environment.fog_light_color=Color("#a3b7c8")
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-28,-58,0)
	sun.light_color=Color("#fff0d7")
	sun.light_energy=1.18
	root.add_child(sun)
	cam=Camera3D.new()
	cam.fov=53.
	root.add_child(cam)
	var field = load("res://scripts/terrain.gd").new()
	field.floors=[[-20.,-14.,20.,64.,0.]]
	field.noise=FastNoiseLite.new()
	field.noise.seed=9
	field.noise.frequency=.018
	field.noise.fractal_octaves=4
	load("res://scripts/river.gd").levels(field._raw_height)
	sample(field,Rect2(58.,-37.,67.,60.))
	root.add_child(field)
	var site=load("res://scripts/glacier_tarn.gd").new().build(field)
	root.add_child(site)
	var sluice=site.get_node("GlacierMeltwaterSluice")
	var host:=FixtureHost.new()
	root.add_child(host)
	sluice._host=host
	sluice.set_physics_process(false)
	sluice._start_race()
	sluice.wooden_float.freeze=true
	var rail:=site.get_node("GlacierOverlookRail") as Node3D
	var footing:=rail.get_child(1) as Node3D
	var eye:=footing.global_position+Vector3(-2.7,1.44,-.32)
	await shot("overlook-timber",eye,footing.global_position+Vector3(1.25,.48,1.35))
	var edge:=Vector3(76.,20.,12.)
	edge.y=field.ground_y(edge.x,edge.z)
	await shot("lower-waterline",edge+Vector3(0.,2.45,1.6),Vector3(79.,19.26,7.0))
	await shot("upper-waterline",Vector3(98.8,40.5,-10.5),Vector3(105.,32.8,-17.8))
	quit()


func sample(field, area: Rect2) -> void:
	field.w=int((field.X1-field.X0)/field.STEP)+1
	field.d=int((field.Z1-field.Z0)/field.STEP)+1
	var hs := PackedFloat32Array()
	hs.resize(field.w*field.d)
	for j in range(maxi(0,floori((area.position.y-field.Z0)/field.STEP)-2),mini(field.d,ceili((area.end.y-field.Z0)/field.STEP)+3)):
		for i in range(maxi(0,floori((area.position.x-field.X0)/field.STEP)-2),mini(field.w,ceili((area.end.x-field.X0)/field.STEP)+3)):
			hs[j*field.w+i]=field.height_at(field.X0+i*field.STEP,field.Z0+j*field.STEP)
	field.heights=hs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEP := .85
	var cols := ceili(area.size.x/STEP)+1
	var rows := ceili(area.size.y/STEP)+1
	for j in rows:
		for i in cols:
			var p := area.position+Vector2(i*STEP,j*STEP)
			st.set_color(Color(load("res://scripts/glacier_tarn.gd").trail_ink(p.x,p.y),0.,0.,0.))
			st.add_vertex(Vector3(p.x,field.ground_y(p.x,p.y),p.y))
	for j in rows-1:
		for i in cols-1:
			var v := j*cols+i
			for index in [v,v+1,v+cols,v+1,v+cols+1,v+cols]:
				st.add_index(index)
	st.generate_normals()
	var terrain_skin := MeshInstance3D.new()
	terrain_skin.mesh=st.commit()
	terrain_skin.material_override=load("res://scripts/terrain.gd").land_material()
	field.add_child(terrain_skin)

func shot(name_: String, eye: Vector3, target: Vector3) -> void:
	cam.look_at_from_position(eye,target)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(name_+".png"))==OK)
	print("Glacier material view: ",name_)
