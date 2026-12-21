extends SceneTree
## Standalone 3D title render, without loading the playable mountain.
func _initialize() -> void:
	run.call_deferred()

func capture(dir: String, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK)

func run() -> void:
	var dir := OS.get_environment("TITLE_CAPTURE_DIR")
	var tight := OS.has_environment("TITLE_ONLY_WATCH")
	if dir.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1120,630)
	var t = load("res://scripts/cliffside_title.gd").new()
	root.add_child(t)
	var nothing := func(): pass
	t.configure(nothing,nothing,nothing,nothing)
	t.refresh_menu(true,PackedInt32Array([1,2]))
	await process_frame
	t.set_process(false)
	for i in 15: t._process(.055)
	if not tight:await capture(dir,"The chase")
	for i in 28: t._process(.055)
	await create_timer(.32).timeout
	if not tight:await capture(dir,"Summit Trail")
	for i in 32:t._process(.055)
	await capture(dir,"Larry watches the ice")
	if not tight:
		root.size=Vector2i(534,900)
		await process_frame
		await process_frame
		await capture(dir,"Portrait")
	root.size=Vector2i(1120,630)
	var saves = load("res://scripts/title_save_picker.gd").new()
	root.add_child(saves)
	t.set_menu_active(false)
	saves.open_new()
	for i in 5:await process_frame
	await capture(dir,"Larry chooses a save")
	saves.queue_free()
	t.queue_free()
	await process_frame
	quit()
