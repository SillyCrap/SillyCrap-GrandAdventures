extends SceneTree
const NormalBake := preload("res://scripts/visual/procedural_rock_normal.gd")

func _initialize() -> void:
	var chiseled := OS.get_environment("ROCK_NORMAL_PROFILE") == "chiseled"
	var img := NormalBake.bake(512, 28107, chiseled)
	var copy := NormalBake.bake(512, 28107, chiseled)
	var height_at := NormalBake._chiseled_height if chiseled else NormalBake.height
	var worst_edge := 0.0
	for i in range(256):
		var t := (float(i) + .5) / 256.0
		worst_edge = maxf(worst_edge, absf(height_at.call(Vector2(t, 0), 28107) - height_at.call(Vector2(t, 1), 28107)))
		worst_edge = maxf(worst_edge, absf(height_at.call(Vector2(0, t), 28107) - height_at.call(Vector2(1, t), 28107)))
	var active := 0
	var max_length_error := 0.0
	var min_z := 1.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var v := Vector3(c.r, c.g, c.b) * 2.0 - Vector3.ONE
			max_length_error = maxf(max_length_error, absf(v.length() - 1.0))
			min_z = minf(min_z, v.z)
			if Vector2(v.x, v.y).length() > .15:
				active += 1
	var coverage := float(active) / float(img.get_width() * img.get_height())
	var deterministic := img.get_data() == copy.get_data()
	print("ROCK NORMAL QA ", img.get_size(), " height seam=", worst_edge, " active=", coverage,
		" unit error=", max_length_error, " min z=", min_z, " repeatable=", deterministic)
	if not deterministic or worst_edge > .00002 or max_length_error > .008 or coverage < .12 or coverage > .85 or min_z < .38:
		quit(2)
		return
	var path := OS.get_environment("ROCK_NORMAL_OUT")
	if not path.is_empty() and img.save_png(path) != OK:
		quit(3)
		return
	var albedo_path := OS.get_environment("ROCK_ALBEDO_OUT")
	if not albedo_path.is_empty() and NormalBake.bake_albedo().save_png(albedo_path) != OK:
		quit(4)
		return
	quit(0)
