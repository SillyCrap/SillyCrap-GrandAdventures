extends Control
## Paint the seat texture at its logical HUD rect without forcing that
## viewport to match logical UI coordinates. The desktop backbuffer scales
## with the actual window/compositor pixels, while Android keeps its budget.

var viewport: SubViewport
var native_pixels := true
var _cast_size := Vector2i.ZERO


func setup(view: SubViewport, desktop_pixels: bool) -> void:
	viewport = view
	native_pixels = desktop_pixels
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport)
	resized.connect(sync_size)


func set_cast_size(value: Vector2i) -> void:
	_cast_size = value
	sync_size()


func sync_size() -> void:
	if not is_instance_valid(viewport) or not is_inside_tree():
		return
	var requested := _cast_size
	if requested == Vector2i.ZERO:
		var pixel_scale := get_viewport().get_stretch_transform().get_scale() if native_pixels else Vector2.ONE
		requested = Vector2i((size * pixel_scale).round()).max(Vector2i(2, 2))
	if viewport.size != requested:
		viewport.size = requested
	queue_redraw()


func _draw() -> void:
	if is_instance_valid(viewport):
		draw_texture_rect(viewport.get_texture(), Rect2(Vector2.ZERO, size), false)
