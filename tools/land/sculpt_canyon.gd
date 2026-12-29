extends "res://tools/land/sculpt_bowl.gd"
## The Ice Canyon's sculpted pieces (sculpt_canyon.py):
##   godot --headless --path . --script res://tools/land/sculpt_canyon.gd -- DIR ground      first: the ground they stand in, for the python to work with
##   godot --headless --path . --script res://tools/land/sculpt_canyon.gd -- DIR             after: assets/models/ice_canyon/*.res
const LAND := preload("res://scripts/world/canyon_land.gd")
const PIECES := ["ice", "jam", "falls", "cave_a", "cave_b", "needle", "pillar"]


func _run() -> void:
	var a := OS.get_cmdline_user_args(); into = "res://assets/models/ice_canyon/"
	if a.size() > 1 and a[1] == "ground":
		for n in ["lantern_land", "dock_land", "farm_land"]: load("res://scripts/world/%s.gd" % n).old = load("res://scripts/world/lower_slopes.gd").ground_y
		var land = LAND.land(); var g = land.g; var h := PackedFloat32Array(); var w := int(LAND.BOX.size.x / 0.5) + 1; var d := int(LAND.BOX.size.y / 0.5) + 1
		for j in d: for i in w: h.append(LAND.ground_y(minf(LAND.BOX.position.x + i * 0.5, LAND.BOX.end.x - 0.6), minf(LAND.BOX.position.y + j * 0.5, LAND.BOX.end.y - 0.6)))
		f = FileAccess.open(a[0] + "/ground.bin", FileAccess.WRITE); f.store_buffer(h.to_byte_array()); f.close(); var flat := func(l): return l.map(func(p): return [p.x, p.y])
		var rooms := {}; for k in 2: var r: Array = LAND.ROOMS[k]; rooms["cave_" + "ab"[k]] = [[r[0].x, r[0].y, r[1]], [r[2].x, r[2].y]]
		f = FileAccess.open(a[0] + "/ground.json", FileAccess.WRITE); f.store_string(JSON.stringify({"from": [LAND.BOX.position.x, LAND.BOX.position.y], "step": 0.5, "w": w, "d": d, "slot": flat.call(LAND.SLOT), "stream": flat.call(LAND.STREAM), "gate": [LAND.GATE.x, LAND.GATE.z, LAND.THROUGH.x, LAND.THROUGH.y], "rooms": rooms, "lip": LAND.LIP})); f.close(); print("ground kept"); quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into)); var some := a.slice(1) if a.size() > 1 else PackedStringArray(PIECES)
	for name in some:
		f = FileAccess.open(a[0] + "/%s.bin" % name, FileAccess.READ)
		for n in [name, name + "_light"]: var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(n, _cut(g, 14.0 if name == "ice" else 400.0, none))
		_keep_solid(name + "_solid", _five())
	print("kept"); quit()
