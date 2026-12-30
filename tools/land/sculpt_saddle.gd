extends "res://tools/land/sculpt_bowl.gd"
## The crag under Wind-Bell Fortress (sculpt_saddle.py):
##   godot --headless --path . --script res://tools/land/sculpt_saddle.gd -- DIR ground      first: the ground it stands on, and what's to go over it
##   godot --headless --path . --script res://tools/land/sculpt_saddle.gd -- DIR             after: assets/models/saddle/*.res


func _run() -> void:
	var a := OS.get_cmdline_user_args(); into = "res://assets/models/saddle/"; var L = load("res://scripts/world/saddle_land.gd")
	if a.size() > 1 and a[1] == "ground":
		var g = L.put_up().get_meta("land").g; f = FileAccess.open(a[0] + "/ground.bin", FileAccess.WRITE)
		f.store_buffer(PackedInt32Array([g.w, g.d, int(g.from.x), int(g.from.y)]).to_byte_array()); var h := PackedFloat32Array(); h.append_array(g.h); f.store_buffer(h.to_byte_array()); f.close()
		f = FileAccess.open(a[0] + "/plan.json", FileAccess.WRITE); f.store_string(JSON.stringify({"hoof": L.HOOF.map(func(q): return [q.x, L.ground_y(q.x, q.z), q.z]), "crown": L.CROWN.map(_two), "quiet": L.FLOORS[3][1].map(_two), "road": L.ROAD.map(_three), "behind": (L.BEHIND + [Vector3(-70.0, 91.2, -533.4)]).map(_three), "top": L.CRAG})); f.close(); quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	f = FileAccess.open(a[0] + "/crag.bin", FileAccess.READ)
	for n in ["crag", "crag_light"]: var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(n, _cut(g, 24.0, none))
	_keep_solid("crag_solid", _five())
	print("kept"); quit()


static func _two(q: Vector2) -> Array: return [q.x, q.y]
static func _three(q: Vector3) -> Array: return [q.x, q.y, q.z]
