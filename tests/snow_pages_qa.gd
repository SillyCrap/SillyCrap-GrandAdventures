extends SceneTree
## Check snow uploads and the shared print pool without constructing the map.
## Run headless for the CPU path or with a display to verify real array uploads.
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	var snow = load("res://scripts/snow_ground.gd").new()
	root.add_child(snow)
	var rendered := DisplayServer.get_name() != "headless"
	if rendered:
		_check(snow._trail_pages != null, "No snow pages on this renderer")
	else:
		# Exercise the exact same dirty regions without a GPU readback.
		snow._trail_pages = Texture2DArray.new()
		snow._page_grid = Vector2i(4,17)
	var p := Vector3(-18,0,-190)
	snow.stamp(p,.32,1.0)
	_check(snow._dirty_pages.size() == 1, "One print should touch one page")
	_check(snow.packed_at(p) > .99, "Missing packed snow")
	print("Stamp bytes ", snow._dirty_pages.size() * snow.PADDED.x * snow.PADDED.y * 3)
	_flush(snow,rendered)
	# Atlas pixel (96,128) borders four pages.
	var seam := Vector3(-12,0,-182)
	snow.stamp(seam,.43,.75,.45)
	snow.sweep(seam,.44)
	_check(snow._dirty_pages.size() == 4, "Corner gutters incomplete")
	_flush(snow,rendered)
	for y in 2:
		for x in 2:
			var tile := Vector2i(x,y)
			var layer: Image = snow._trail_pages.get_layer_data(y*4+x) if rendered else snow._page_image(tile)
			for dy in [-1,0]:
				for dx in [-1,0]:
					var pixel := Vector2i(96+dx,128+dy)
					var local: Vector2i = pixel - tile*snow.PAGE + Vector2i.ONE
					_check(layer.get_pixelv(local).is_equal_approx(snow.image.get_pixelv(pixel)), "Unmatched page gutter")
	var edge := Vector3(23.875,0,67.875)
	snow.stamp(edge,.26,.93)
	_check(snow._dirty_pages.size() == 1 and snow._dirty_pages.has(Vector2i(3,16)), "Last partial page")
	_flush(snow,rendered)
	var patch = load("res://scripts/snow_ground.gd").new(Rect2(0,0,8,8),true)
	_check(patch._trail_pages == null and patch.texture != null, "Small patch fallback")
	patch.free()
	snow.free()
	var fx = load("res://scripts/snow_fx.gd").new()
	root.add_child(fx)
	for i in fx.MAX_PRINTS + 6:
		fx.footprint(Vector3(i,0,0),Vector3.FORWARD)
	_check(fx.print_count() == fx.MAX_PRINTS, "Track pool grew")
	for i in 6:
		_check(fx.mark_xf[i].origin.x == fx.MAX_PRINTS + i, "Same-frame print overwritten")
	fx._process(8.0)
	fx.groove(Vector3.ZERO,Vector3.RIGHT,Vector3(0,.8,.6))
	fx._process(6.1)
	_check(fx.print_count() == 1 and fx.marks.visible_instance_count == 1, "Dead tracks still visible")
	_check(fx.mark_shapes[0] == 1 and fx.mark_xf[0].basis.y.is_equal_approx(Vector3(0,.8,.6)), "Groove orientation")
	fx._process(8.0)
	_check(fx.marks.visible_instance_count == 0 and not fx.is_processing(), "Idle tracks still update")
	fx.free()
	print("SNOW PAGES ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func _flush(snow, rendered: bool) -> void:
	if rendered:
		snow._upload_trail()
	else:
		snow._dirty_pages.clear()
