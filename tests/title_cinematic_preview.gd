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
	await capture(dir,"The leap")
	for i in 28: t._process(.055)
	await create_timer(.32).timeout
	await capture(dir,"Summit Trail")
	root.size=Vector2i(534,900)
	await process_frame
	await process_frame
	await capture(dir,"Portrait")
	t.queue_free()
	await process_frame
	quit()
