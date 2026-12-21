extends SceneTree
const MENU := preload("res://scripts/cliffside_title.gd")
var called: Array[String] = []
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var screen := MENU.new()
	screen.configure(func(): called.append("new"), func(): called.append("load"), func(): called.append("settings"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = Vector2i.ZERO
	root.add_child(screen)
	root.size = Vector2i(1280,720)
	await process_frame
	if screen.load_button.disabled != true: fail("Load should need a save");return
	if not screen.play_button.has_focus(): fail("New should receive initial focus");return
	screen.navigate(1)
	screen.activate_focused()
	if called != ["settings"]: fail("Disabled load was not skipped");return
	screen.refresh_menu(true, PackedInt32Array([1,2,3,4,5]))
	screen.navigate(-1)
	screen.activate_focused()
	if called != ["settings","load"] or not screen.seats.text.contains("P5 ✓"): fail("Save/party did not refresh");return
	screen.navigate(-1)
	screen.activate_focused()
	if called != ["settings","load","new"]: fail("New should use the real callback");return
	for i in 125: await process_frame
	if screen._beat < 1 or screen._anim(screen._larry) == null:
		fail("Authored character performance did not advance");return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("title-landscape.png")
		screen._process(1.4)
		screen._anim(screen._stiffles).seek(.39,true)
		screen._anim(screen._larry).seek(.43,true)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("title-goof.png")
	root.size = Vector2i(560,900)
	await process_frame
	await process_frame
	var ext := screen._menu.get_combined_minimum_size()*screen._menu.scale
	if screen._menu.position.x < 0.0 or screen._menu.position.y < 0.0 or screen._menu.position.x+ext.x > 560.0 or screen._menu.position.y+ext.y > 901.0:
		fail("Portrait: menu clips at "+str(screen._menu.position)+" "+str(ext));return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("title-portrait.png")
	screen.hide()
	if screen._stage.render_target_update_mode != SubViewport.UPDATE_DISABLED or screen.is_processing():
		fail("Title render keeps ticking after gameplay starts");return
	print("TITLE QA PASS: new/load/settings, five seats, acting, portrait layout, and dormant viewport")
	screen.queue_free()
	await process_frame
	quit()
func fail(message: String) -> void:
	printerr(message)
	quit(1)
