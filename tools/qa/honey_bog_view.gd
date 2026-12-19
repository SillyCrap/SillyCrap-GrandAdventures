extends SceneTree
## Fixed boardwalk view with the shipping mobile budget. Use a real renderer.
## godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 800x450 --script tools/qa/honey_bog_view.gd
## An optional argument after -- provides a PNG output path.
const EYE := Vector3(-158.4, -29.1, -49.6)
const AIM := Vector3(-171.4, -30.1, -66.8)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Honey Bog needs a display to count visible and shadow draws.")
		quit(1)
		return
	seed(49)
	var main = load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget = true
	root.add_child(main)
	while not main.is_processing():
		await process_frame
	RenderingServer.render_loop_enabled = false
	main.start(false)
	var player = main.stiffles
	player.global_position = Vector3(-161.5, -31.15, -53.4)
	player.velocity = Vector3.ZERO
	player.facing = Vector3(AIM.x - EYE.x, 0, AIM.z - EYE.z).normalized()
	for i in 14:
		await physics_frame
	var view = main.players[0]
	view.cam.process_mode = Node.PROCESS_MODE_DISABLED
	var camera: Camera3D = view.cam.cam
	camera.top_level = true
	camera.global_position = EYE
	camera.look_at(AIM)
	camera.fov = 56.0
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	var vp: Viewport = view.vp
	var draws := 0
	var primitives := 0
	for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
		draws += vp.get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		primitives += vp.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var memory := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	print("Honey Bog ", vp.get_visible_rect().size, " draws=", draws,
		" primitives=", primitives, " renderer_bytes=", memory)
	if draws == 0 or primitives == 0:
		push_error("Renderer returned no geometry for the Honey Bog view.")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.size() and vp.get_texture().get_image().save_png(args[0]) != OK:
		push_error("Could not write " + args[0])
		quit(1)
		return
	quit()
