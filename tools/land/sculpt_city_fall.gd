extends "res://tools/land/sculpt_bowl.gd"
## The rock and the ice round the fall in Three Lantern City (sculpt_city_fall.py):
##   godot --headless --path . --script res://tools/land/sculpt_city_fall.gd -- DIR ground      first: the ground it stands on
##   godot --headless --path . --script res://tools/land/sculpt_city_fall.gd -- DIR             after: assets/models/city_fall/*.res


func _run() -> void:
	var a := OS.get_cmdline_user_args(); into = "res://assets/models/city_fall/"
	if a.size() > 1 and a[1] == "ground":
		var g = load("res://scripts/world/city_land.gd").put_up().get_meta("land").g; f = FileAccess.open(a[0] + "/ground.bin", FileAccess.WRITE)
		f.store_buffer(PackedInt32Array([g.w, g.d, int(g.from.x), int(g.from.y)]).to_byte_array()); var h := PackedFloat32Array(); h.append_array(g.h); f.store_buffer(h.to_byte_array()); f.close(); quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	for name in (a.slice(1) if a.size() > 1 else PackedStringArray(["rock", "ice"])):
		f = FileAccess.open(a[0] + "/%s.bin" % name, FileAccess.READ)
		for n in [name, name + "_light"]: var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(n, _cut(g, 400.0, none))
		_keep_solid(name + "_solid", _five())
	print("kept"); quit()
