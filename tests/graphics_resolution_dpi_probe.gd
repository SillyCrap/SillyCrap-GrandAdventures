extends SceneTree

func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var panel_script: Script = load("res://scripts/player_view_panel.gd")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(2560, 1600)
	var panel = panel_script.new()
	var view := SubViewport.new()
	panel.setup(view, true)
	root.add_child(panel)
	panel.size = Vector2(640, 800)
	await process_frame
	var desktop := view.size
	panel.native_pixels = false
	panel.sync_size()
	var mobile := view.size
	panel.set_cast_size(Vector2i(960, 540))
	var cast := view.size
	print("GRAPHICS_PIXEL_GRID ", root.size, " scale ", root.get_stretch_transform().get_scale(), " seat: ", desktop, " Android logical ", mobile, " cast ", cast)
	quit(0 if desktop == Vector2i(1280, 1600) and mobile == Vector2i(640, 800) and cast == Vector2i(960, 540) else 1)
