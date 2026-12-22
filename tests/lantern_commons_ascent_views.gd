extends SceneTree
## Actual plaza and terrace builders with production floor slabs for commons ascent comparisons.
## Run with a display set, supplying an absolute output directory after --.
## No screenshot depends on save data, time of day, player input, or roaming NPCs.
var cam: Camera3D
var scene: Node3D
var out: String
var town
var level
var day

func _initialize() -> void:
	run.call_deferred()


func shot(label: String, eye: Vector3, aim: Vector3, fov := 38.0) -> void:
	cam.position = eye
	cam.fov = fov
	cam.look_at(aim)
	for i in 2: await RenderingServer.frame_post_draw
	print("SHOT ", label, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var file := out.path_join(label+".png")
	if root.get_texture().get_image().save_png(file) != OK:
		push_error("Could not write " + file)
		quit(1)


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This rendering comparison needs a display.")
		quit(2)
		return
	seed(42)
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() else ProjectSettings.globalize_path("user://town-views")
	if not out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Choose a writable absolute output path.")
		quit(2)
		return
	var main = load("res://scenes/main.tscn").instantiate()
	main._environment()
	var canvas = CanvasLayer.new()
	day = load("res://scripts/day_cycle.gd").new().setup(main, canvas)
	scene = Node3D.new()
	root.add_child(scene)
	for ch in main.get_children():
		main.remove_child(ch)
		scene.add_child(ch)
	main.free()
	canvas.free()
	day.free()
	cam = Camera3D.new()
	scene.add_child(cam)
	cam.far = 1700
	level = load("res://scripts/level.gd").new()
	level._materials()
	level.snow_ground = load("res://scripts/snow_ground.gd").new()
	level.add_child(level.snow_ground)
	level.ground(Vector3(-18, 0, -14), Vector3(18, 0, 16))
	level.ground(Vector3(-10, 0.8, -20), Vector3(10, 0.8, -14))
	level.ground(Vector3(-10, 1.6, -26), Vector3(10, 1.6, -20))
	level.ground(Vector3(-14, 2.4, -44), Vector3(14, 2.4, -26))
	level.ground(Vector3(-14,8.4,-78),Vector3(14,8.4,-44))
	level._rock_path()
	level._town()
	if "--before" not in args:load("res://scripts/lantern_commons_ascent.gd").install(level,level.snow_ground)
	level._walkways()
	town = load("res://scripts/town_ext.gd").new()
	town.level = level
	town._street()
	level.add_child(town)
	# Flush the initial route mask before freezing the scene.
	level.snow_ground._upload_trail()
	_sample_terrain(level)

	scene.add_child(level)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,800)
	await shot("gate-approach",Vector3(-2.6,1.8,-5.2),Vector3(0,2.55,-15.5),60.)
	await shot("main-rises",Vector3(-4.6,2.1,-10.4),Vector3(1.2,2.7,-24.8),66.)
	await shot("terrace-return",Vector3(1.3,4.15,-29.1),Vector3(0,1.4,-12.1),65.)
	quit()


func _sample_terrain(level_:Node3D)->void:
	var file:=FileAccess.open("/tmp/lantern-commons-native-terrain.bin",FileAccess.READ)
	if file==null:printerr("Need actual terrain sample from tests/lantern_commons_ascent_qa.gd -- --sample");return
	var data:Dictionary=file.get_var()
	var ts=load("res://scripts/terrain.gd");var t=ts.new()
	t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
	var vv:PackedVector3Array=data.vertices
	var rw:int=(t.w-1)*t.SUB+1;var step:float=t.STEP/t.SUB
	var paths=load("res://scripts/paths.gd");var glacier=load("res://scripts/glacier_tarn.gd")
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i0:=floori((-42.-t.X0)/step);var i1:=ceili((42.-t.X0)/step)
	var j0:=floori((-79.-t.Z0)/step);var j1:=ceili((25.-t.Z0)/step)
	var cols:=i1-i0+1;var rows:=j1-j0+1
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var p:=vv[j*rw+i]
			st.set_color(Color(maxf(paths.weight(p.x,p.z),glacier.trail_ink(p.x,p.z)),0.,maxf(paths.lush(p.x,p.z),glacier.bank_cover(p.x,p.z)),paths.thermal(p)))
			st.add_vertex(p)
	for j in rows-1:
		for i in cols-1:
			var a:=j*cols+i
			for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
	st.generate_normals()
	var geom:=MeshInstance3D.new();geom.mesh=st.commit();geom.material_override=ts.land_material();t.add_child(geom);level_.add_child(t)
