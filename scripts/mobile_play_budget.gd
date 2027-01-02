extends RefCounted
## Android budget for effects that are duplicated per view. (Resting whoever's far away is for every device now:
## see far_rest.gd.)


static func cover(parent: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "MobileColdBootCover"
	layer.layer = 55
	parent.add_child(layer)
	var screen := ColorRect.new()
	screen.color = Color(0.075,0.107,0.15)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	center.add_child(col)
	var title := Label.new()
	title.text = "STIFFLES & LARRY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Color(1.0,0.78,0.41))
	title.add_theme_font_size_override("font_size",44)
	col.add_child(title)
	var status := Label.new()
	status.text = "Getting the mountain ready…"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color",Color(0.91,0.92,0.94))
	status.add_theme_font_size_override("font_size",21)
	col.add_child(status)
	return layer


static func trim_camera(camera: PetCamera) -> void:
	# No changes to the near snow sparkle, ground powder, streaks or atmosphere.
	# The little distant haze flakes overlap a lot on smaller mobile displays.
	if camera.haze:
		camera.haze.amount = 365
		camera.haze.preprocess = 3.5
		var quad := preload("res://scripts/visual/weather_particles.gd").mesh(camera.haze) as QuadMesh
		if quad:
			quad.size *= 1.13
