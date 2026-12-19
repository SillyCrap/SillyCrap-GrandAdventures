extends SceneTree
## Compare the same static Lantern Town cameras between two builds.
## Run from the repository root on a machine with a display and a clean game profile.
## godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 --script tests/lantern_town_views.gd -- /absolute/output/directory
## Use a fresh output directory. The fixture excludes actors, quests and weather,
## and reports draw calls and primitives only. Two and five views share one world.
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
	level._town()
	level._walkways()
	town = load("res://scripts/town_ext.gd").new()
	town.level = level
	town._street()
	town._skyline()
	print("roofs ", town.skyline.multimesh.instance_count)
	level.add_child(town)
	# Flush the initial route mask before freezing the scene.
	level.snow_ground._upload_trail()
	level._far_mountains()
	level.terrain = load("res://scripts/terrain.gd").new().build(level.floors)
	level.add_child(level.terrain)
	scene.add_child(level)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	await shot("lookout", Vector3(0, 1.52, 57.2), Vector3(0, -9, 175))
	await shot("high", Vector3(-5, 4.8, 58.0), Vector3(0, -12, 175))
	await shot("sky", Vector3(-40, 61, 86), Vector3(0, -18, 192), 46.)
	await shot("tower", Vector3(-6, 2.6, 5.6), Vector3(14.2, 7.4, -8.5), 43.0)
	await shot("plaza", Vector3(-7.6, 3.1, 6.9), Vector3(6.5, 6.25, -9.), 52.)
	await shot("gate", Vector3(-3.35, 1.6, 2.5), Vector3(1, 3.5, -12.5), 39.)
	await shot("market", Vector3(-4, 2.4, 6.5), Vector3(6, 3.5, -10), 50.)
	await shot("reverse", Vector3(-.5, 2.25, 5), Vector3(.3, 2.9, 20), 46.)
	await shot("street", Vector3(-1.45, 2.1, 43), Vector3(0.2, 1.9, 63), 44.)
	await shot("lane", Vector3(-1.5, 2.05, 21.), Vector3(-2.6, 1.1, 41.), 54.)
	await shot("aerial", Vector3(-28, 22, 27), Vector3(0, 3, -4), 49.)
	cam.current = false
	root.disable_3d = true
	for n in [2, 5]:
		await split(n)
	quit()


func split(n: int) -> void:
	var eyes := [Vector3(0, 1.52, 57.2), Vector3(-4, 2.4, 6.5), Vector3(-3.35, 1.6, 2.5),
		Vector3(-1.45, 2.1, 43), Vector3(-6, 2.6, 5.6)]
	var aims := [Vector3(0, -9, 175), Vector3(6, 3.5, -10), Vector3(1, 3.5, -12.5),
		Vector3(.2, 1.9, 63), Vector3(14.2, 7.4, -8.5)]
	var views := []
	var rects = load("res://scripts/main.gd").layout_rects(range(1, n+1), Vector2(960, 540))
	for i in n:
		var vp := SubViewport.new()
		vp.size = Vector2i(rects[i+1].size)
		vp.world_3d = root.world_3d
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		views.append(vp)
		var view := Camera3D.new()
		vp.add_child(view)
		view.position = eyes[i]
		view.fov = [38., 50., 39., 44., 43.][i]
		view.far = 1700
		view.look_at(aims[i])
	for k in 3:
		await RenderingServer.frame_post_draw
	var draws := 0
	var prim := 0
	for vp in views:
		for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
			draws += vp.get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			prim += vp.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		vp.queue_free()
	print("SPLIT ", n, " draws ", draws, " prim ", prim, " total ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await process_frame
