extends SceneTree
## Isolates the actual plaza and lower street builders to compare changed materials.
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
	level._town()
	level._walkways()
	town = load("res://scripts/town_ext.gd").new()
	town.level = level
	town._street()
	level.add_child(town)
	# Flush the initial route mask before freezing the scene.
	level.snow_ground._upload_trail()
	level._far_mountains()
	scene.add_child(level)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(832,468)
	await shot("plaza",Vector3(-4.8,1.85,7.3),Vector3(10.3,2.9,-5.8),54.)
	await shot("lane",Vector3(.34,1.55,23.4),Vector3(-5.4,2.4,35.6),63.)
	quit()
