extends SceneTree
## Run in Movie Maker mode at 30 fps for a short deterministic title capture.
func _initialize() -> void:
	record.call_deferred()

func record() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(896,504)
	var title = load("res://scripts/cliffside_title.gd").new()
	root.add_child(title)
	title.refresh_menu(true,PackedInt32Array([1]))
	for frame in 174:
		await process_frame
	title.queue_free()
	await process_frame
	quit()
