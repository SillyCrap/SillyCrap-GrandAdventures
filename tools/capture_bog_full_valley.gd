extends SceneTree
## Run only in a full project with visual assets, non-headless, from the candidate branch.
## Save uses the real player SubViewport; no substitute terrain patch or sky.
const GAME := preload("res://scenes/main.tscn")
const VIEWS := [
	[Vector3(-137, -5, -53), Vector3(-173, -29.6, -94), 53.0, "bog-full-valley"],
	[Vector3(-153, -27.9, -48), Vector3(-170, -30.7, -69), 52.0, "bog-south-boardwalk"],
	[Vector3(-178, -28.0, -103), Vector3(-183, -30.9, -115), 55.0, "bog-amber-and-mist"],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = GAME.instantiate()
	root.add_child(game)
	game.start(false)
	for i in 8:
		await physics_frame
	if game.level == null or game.level.valley == null or game.level.valley.bog == null:
		printerr("BOG_FULL_SCENE_NOT_READY")
		quit(2)
		return
	if game.hud != null:
		game.hud.hide()
	var player_view := game.players[0].vp as SubViewport
	player_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera := Camera3D.new()
	camera.near = 0.10
	camera.far = 460.0
	player_view.add_child(camera)
	camera.make_current()
	var out := "user://bog-review"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	var dir_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if dir_error != OK:
		printerr("BOG_REVIEW_OUTPUT_FAILED ", out, " ", dir_error)
		quit(3)
		return
	for frame in VIEWS:
		camera.global_position = frame[0]
		camera.look_at(frame[1] as Vector3)
		camera.fov = frame[2]
		for i in 6:
			await process_frame
			RenderingServer.force_draw(true)
		await process_frame
		RenderingServer.force_sync()
		var img := player_view.get_texture().get_image()
		var path := out.path_join(String(frame[3]) + ".jpg")
		if img == null or img.is_empty() or img.save_jpg(path, 0.86) != OK:
			printerr("BOG_FULL_CAPTURE_FAILED ", frame[3])
			quit(4)
			return
		print("BOG_FULL_GAME_CAMERA ", frame[3], " ", img.get_size())
	quit()
