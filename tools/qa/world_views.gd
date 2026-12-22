extends SceneTree
## Capture one repeatable view per chart site with mobile gameplay budgets.
## godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 800x450 --script tools/qa/world_views.gd -- /absolute/output
## For bounded memory, pass a few IDs after the directory per launch, e.g. shaft passage hive.
## Omit IDs only to run the entire tour in one process.
var destination: String
var main
var player
var view
var failed := false
var captured := 0
# Positions are offsets from the same site anchors used by the exploration map.
const EYES := {
	"lantern_town": Vector3(-7, 3, 6), "jade_valley": Vector3(14, 11, 23),
	"west_pass": Vector3(-6, 5, 6), "medusa_hollow": Vector3(-6, 4, 7),
	"honey_bog": Vector3(16, 10, 16), "bee_cave": Vector3(7, 5, 14),
	"east_terraces": Vector3(-23, 14, 12), "cloud_dock": Vector3(-15, 9, 17),
	"glacier_overlook": Vector3(-7, 6, 9), "medusa_shrine": Vector3(-9, 5, 5),
	"ice_canyon": Vector3(0, 2.6, 6), "summit_camp": Vector3(-5, 5, 9),
	"lantern_pass": Vector3(14, 8, 18), "wind_bell": Vector3(9, 9, 16),
	"frost_spires": Vector3(14, 9, 16), "alfs_plateau": Vector3(-10, 8, 15),
	"monastery": Vector3(11, 8, 19), "jade_mine": Vector3(7, 5, 11),
	"mount_gloom": Vector3(-13, 9, 12), "gloom_wharf": Vector3(5, 6, 9),
	"bear_wharf": Vector3(-9, 7, 9), "bear_watch_terrace": Vector3(-5, 4, 6),
	"bears_peak": Vector3(10, 8, 14),
}

# Fixed player, eye, target and vertical FOV. Keep gameplay fog and both
# characters in the world. Use the same order before and after a change.
const APPROACHES := {
	"brassworks": [Vector3(-169.010,173.,-892.435),Vector3(-181.274,181.4,-890.435),Vector3(-165.626,175.15,-892.765),54.],
	"brassworks_grate": [Vector3(-169.010,173.,-892.435),Vector3(-176.275,178.45,-891.726),Vector3(-165.102,175.89,-891.510),59.],
	"brassworks_lane": [Vector3(-169.010,173.,-892.435),Vector3(-169.488,175.05,-898.367),Vector3(-164.631,175.32,-888.743),66.],
	"spires_banks": [Vector3(13.29,100.7,-550.90),Vector3(91.82,111.34,-557.07),Vector3(92.28,102.7,-590.98),64.],
	"spires_street": [Vector3(13.29,100.7,-550.90),Vector3(13.36,102.34,-554.2),Vector3(11.6,101.96,-546.18),66.],
	"spires_gorge": [Vector3(66.8,107.42,-589.04),Vector3(100.52,114,-553.94),Vector3(85.68,103,-605.88),54.],
	"spires_valley": [Vector3(5.77,106.66,-571.56),Vector3(37.51,114.8,-537.48),Vector3(22.4,103.1,-588),54.],
	"spires_wind": [Vector3(5.77,106.66,-571.56),Vector3(33.21,115.1,-551),Vector3(22.4,104,-588),59.],
	"spires_east": [Vector3(55,105.2,-594),Vector3(95.57,114,-571.26),Vector3(85,104,-608),58.],
	"spires_takeoff": [Vector3(6.05,107.25,-571.63),Vector3(1.44,108.55,-570.32),Vector3(26.18,107.4,-577.39),65.],
	"camp_gate": [Vector3(64,84.2,-474),Vector3(65,88.5,-459),Vector3(64,87,-491),58.],
	"camp_yard": [Vector3(64,84.2,-485),Vector3(76,90.7,-480),Vector3(60.7,85.5,-499),62.],
	"camp_wide": [Vector3(64,84.2,-485),Vector3(133,157,-417),Vector3(64,86,-506),53.],
	"camp_obstacles": [Vector3(98,86.2,-478),Vector3(134,118,-457),Vector3(104,86,-503),55.],
	"camp_site": [Vector3(64,84.2,-485),Vector3(65,190,-459),Vector3(65,84,-506),59.],
	"spires_market": [Vector3(-8,104.2,-576),Vector3(9,116,-558),Vector3(-7,107,-577),62.],
	"spires_town": [Vector3(55,105.2,-594),Vector3(27,123,-582),Vector3(62,106,-594),61.],
	"spires_inside": [Vector3(127.6,108.6,-603.35),Vector3(127.85,109.66,-602.36),Vector3(126.58,109.46,-606.2),78.],
	"spires_homes": [Vector3(118,106.2,-612),Vector3(111,111.6,-615),Vector3(120,109,-599),66.],
	"bank": [Vector3(-177.1,-29.2,-128.75),Vector3(-176,-27.9,-124.4),Vector3(-181.8,-27.1,-136.4),54.],
	"inlet": [Vector3(-181,-29.8,-134),Vector3(-182.8,-28.2,-127.9),Vector3(-180.3,-27.6,-136.95),59.],
	"basin": [Vector3(-171,-29.8,-114),Vector3(-158,-21.4,-120),Vector3(-177.5,-28.6,-128.8),56.],
	"outside": [Vector3(-154,-30.8,-47),Vector3(-144,-21,-39),Vector3(-179,-30,-82),55.],
	"dock_trail": [Vector3(59.7,32.25,-65),Vector3(65.8,34.8,-71.2),Vector3(123,53,-60.5),58.],
	"dock_ravine": [Vector3(59.7,32.25,-65),Vector3(58.4,43.8,-87.4),Vector3(95,42,-63.6),58.],
	"climb": [Vector3(-120,96,-552),Vector3(-130,99,-548),Vector3(-94,99,-562),56.],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].is_absolute_path():
		push_error("Provide a display and an absolute screenshot directory after --")
		quit(1)
		return
	destination = args[0]
	if DirAccess.make_dir_recursive_absolute(destination) != OK:
		quit(1)
		return
	seed(49)
	main = load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget = true
	root.add_child(main)
	while not main.is_processing():
		await process_frame
	RenderingServer.render_loop_enabled = false
	main.start(false)
	view = main.players[0]
	player = main.stiffles
	var wanted := args.slice(1)
	for site: Dictionary in main.exploration_map.SITES:
		if not wanted.is_empty() and site.id not in wanted:
			continue
		var anchor: Vector3 = main.exploration_map._real_anchors.get(site.id, site.at)
		await _capture(site.id, anchor, EYES.get(site.id, Vector3(6, 5, 9)))
	if wanted.is_empty() or "exchange" in wanted:
		await _capture("exchange", Vector3(-40, -205, -116), Vector3(0, 2.8, 4))
	if wanted.is_empty() or "shaft" in wanted:
		await _capture("shaft", Vector3(-40, -205, -79), Vector3(-.56, 2.38, 4))
	if wanted.is_empty() or "gallery" in wanted:
		await _capture("gallery", Vector3(-40, -205, -102), Vector3(-.7, 3, 6))
	if wanted.is_empty() or "switchback" in wanted:
		await _capture("switchback", Vector3(-120, 95, -552), Vector3(-10, 4, 4))
	if wanted.is_empty() or "hive" in wanted:
		await _capture("hive", Vector3(-181, -58.5, -193), Vector3(0, 2.6, 4))
	if wanted.is_empty() or "passage" in wanted:
		await _capture("passage", Vector3(-178.4, -45.64, -164.5), Vector3(-.45, 4.3, 3.6))
	if wanted.is_empty() or "ash" in wanted:
		await _capture("ash", Vector3(-40, -194, -208), Vector3(-.4, 2.58, 4.2))
	for id: String in APPROACHES:
		if wanted.is_empty() or id in wanted:
			var shot: Array = APPROACHES[id]
			await _frame(id,shot[0],shot[1],shot[2],shot[3],54)
	if captured == 0 or (not wanted.is_empty() and captured != wanted.size()):
		push_error("Check requested site IDs")
		failed = true
	print("Survey complete")
	quit(1 if failed else 0)


func _capture(label: String, at: Vector3, offset: Vector3) -> void:
	await _frame(label,at+Vector3.UP*.4,at+offset,at+Vector3.UP*1.3,58.,24)


func _frame(label: String, feet: Vector3, eye: Vector3, aim: Vector3, lens: float, settle: int) -> void:
	RenderingServer.render_loop_enabled = false
	var camera: Camera3D = view.cam.cam
	camera.top_level = false
	view.cam.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = feet
	player.velocity = Vector3.ZERO
	player.facing = (aim-eye).slide(Vector3.UP).normalized()
	view.cam.snap()
	for i in settle:
		await physics_frame
	view.cam.process_mode = Node.PROCESS_MODE_DISABLED
	camera.top_level = true
	camera.global_position = eye
	camera.look_at(aim)
	camera.fov = lens
	RenderingServer.render_loop_enabled = true
	for j in 3:
		await RenderingServer.frame_post_draw
	var vp: Viewport = view.vp
	var draws := 0
	var primitives := 0
	for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
		draws += vp.get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		primitives += vp.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	captured += 1
	print("WORLD ", label, " ", draws, " ", primitives, " ", player.global_position)
	if draws == 0 or vp.get_texture().get_image().save_png(destination.path_join(label + ".png")) != OK:
		failed = true
		push_error("Failed to render " + label)
