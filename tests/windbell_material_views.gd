extends SceneTree
## Real fortress builder and height function, with cropped mountain terrain.
## Run on a desktop Godot display using Compatibility.
class Hill extends Node3D:
	var field: Node3D
	func ground_y(x: float,z: float) -> float:
		return field.height_at(x,z)
	func land_face_y(x: float,z: float) -> float:
		return ground_y(x,z)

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
	seed(82)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(928,522)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#a1bcd5")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_sky_contribution=0.
	sky.environment.ambient_light_color=Color("#bed0e9")
	sky.environment.ambient_light_energy=.41
	sky.environment.fog_enabled=true
	sky.environment.fog_density=.009
	sky.environment.fog_light_color=Color("#9fb6cd")
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-27,-44,0)
	sun.light_color=Color("#fff0da")
	sun.light_energy=1.04
	root.add_child(sun)
	var hill:=Hill.new()
	hill.field=load("res://scripts/high_mountain.gd").new()
	hill.add_child(hill.field)
	root.add_child(hill)
	var fort:=load("res://scripts/wind_bell_fortress.gd").new().build(hill) as Node3D
	hill.add_child(fort)
	var floor:=SurfaceTool.new()
	floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CORNER:=Vector2(-142.,-540.)
	const STEP:=1.20
	const COLS:=107
	const ROWS:=106
	for j in ROWS:
		for i in COLS:
			var p:=CORNER+Vector2(i,j)*STEP
			var path:=float(fort.path_ink(p.x,p.y))
			floor.set_color(Color(path,0.,0.,0.))
			floor.add_vertex(Vector3(p.x,hill.ground_y(p.x,p.y),p.y))
	for j in ROWS-1:
		for i in COLS-1:
			var v:=j*COLS+i
			for idx in [v,v+1,v+COLS,v+1,v+COLS+1,v+COLS]:
				floor.add_index(idx)
	floor.generate_normals()
	var mountain_skin:=MeshInstance3D.new()
	mountain_skin.mesh=floor.commit()
	mountain_skin.material_override=load("res://scripts/terrain.gd").land_material()
	hill.add_child(mountain_skin)
	cam=Camera3D.new()
	cam.fov=61.
	root.add_child(cam)
	await shot("windbell-masonry",fort.position+Vector3(4.85,2.45,14.25),fort.position+Vector3(.2,2.1,5.4))
	await shot("windbell-court",fort.position+Vector3(11.8,9.1,17.2),fort.position+Vector3(-2.3,4.1,-3.5))
	quit()


func shot(name_: String, eye: Vector3, aim: Vector3) -> void:
	cam.look_at_from_position(eye,aim)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out.path_join(name_+".png"))==OK)
	print("WINDBELL VIEW ",name_)
