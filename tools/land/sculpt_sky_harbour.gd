extends "res://tools/land/sculpt_bowl.gd"
## What sculpt_sky_harbour.py worked out, as Godot likes it (assets/models/sky_harbour/*.res):
##   godot --headless --path . --script res://tools/land/sculpt_sky_harbour.gd -- DIR


func _run() -> void:
	into = "res://assets/models/sky_harbour/"; var d := OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into)); var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/plan.json"))
	for isle in plan.isles:
		f = FileAccess.open(d + "/%s.bin" % isle, FileAccess.READ)
		for name in [isle, isle + "_light"]: var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(name, _cut(g, 24.0, none))
		_keep_solid(isle + "_solid", _five()); var how: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/%s_h.json" % isle)); var all := FileAccess.get_file_as_bytes(d + "/%s_h.bin" % isle).to_float32_array(); var many := all.size() / 4; var k := 0
		for layer in ["h", "snow", "green", "wet"]: how[layer] = all.slice(k * many, (k + 1) * many); k += 1
		plan.isles[isle]["ground"] = how
	f = FileAccess.open(d + "/crumbs.bin", FileAccess.READ); var near := []; var light := []
	for name in plan.crumbs: near.append(_cut(_five(), 400.0)[0]); light.append(_cut(_five(), 400.0)[0])
	_keep("crumbs", near); _keep("crumbs_light", light); var more := Resource.new(); more.set_meta("plan", plan); ResourceSaver.save(more, into + "plan.res", ResourceSaver.FLAG_COMPRESS); print("kept"); quit()
