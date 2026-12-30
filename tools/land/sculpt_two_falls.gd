extends "res://tools/land/sculpt_bowl.gd"
## The ice at Two Falls Camp (sculpt_two_falls.py):
##   godot --headless --path . --script res://tools/land/sculpt_two_falls.gd -- DIR ground      first: the ground it hangs on
##   godot --headless --path . --script res://tools/land/sculpt_two_falls.gd -- DIR             after: assets/models/two_falls/*.res


func _run() -> void:
	var a := OS.get_cmdline_user_args(); into = "res://assets/models/two_falls/"
	if a.size() > 1 and a[1] == "ground":
		var LAND = load("res://scripts/world/falls_land.gd")
		for q in [["ground", LAND.land()], ["shelf", LAND.shelf_land()]]:      # (as it is, and as it'd be if there weren't a cave under the shelf)
			var g = q[1].g; f = FileAccess.open(a[0] + "/%s.bin" % q[0], FileAccess.WRITE)
			f.store_buffer(PackedInt32Array([g.w, g.d, int(g.from.x), int(g.from.y)]).to_byte_array()); var h := PackedFloat32Array(); h.append_array(g.h); f.store_buffer(h.to_byte_array()); f.close()
		var flat := func(line): return Array(line).map(func(v): return [v.x, v.y, v.z] if v is Vector3 else [v.x, v.y])
		f = FileAccess.open(a[0] + "/plan.json", FileAccess.WRITE); f.store_string(JSON.stringify({"way": flat.call(LAND.HUSH), "floor": flat.call(LAND.HOLLOW), "y": LAND.DEEP_IN, "spring": [LAND.SPRING.x, LAND.SPRING.y, LAND.SPRING.z], "pond": [LAND.POND.x, LAND.POND.y, LAND.POND.z]})); f.close(); quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	for name in (a.slice(1) if a.size() > 1 else PackedStringArray(["still", "spray", "pillar", "hollow"])):
		f = FileAccess.open(a[0] + "/%s.bin" % name, FileAccess.READ)
		for n in [name, name + "_light"]: var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(n, _cut(g, 9.0 if name == "hollow" else 400.0, none))      # (in blocks, where there are lamps: only so many of them light any one thing)
		_keep_solid(name + "_solid", _five())
	print("kept"); quit()
