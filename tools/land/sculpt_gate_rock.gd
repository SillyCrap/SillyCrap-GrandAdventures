extends "res://tools/land/sculpt_bowl.gd"
## The rock two of the hidden gates stand in (sculpt_gate_rock.py), in the gate's own metres (+z in front of it):
##   godot --headless --path . --script res://tools/land/sculpt_gate_rock.gd -- DIR ground      first: the ground round them, and the way in that has to stay open
##   godot --headless --path . --script res://tools/land/sculpt_gate_rock.gd -- DIR             after: assets/models/dungeons/gate_rock/*.res
## What stands there: the dungeon, the script that puts it up, and the way its own test walks in by.
const GATES := {"dragon": ["dragon_kings_vault", "dragon_highlake_recess", "doc-dragon-highlake-native-route"], "weaver": ["weaver_maidens_loom", "weaver_summit_recess", "doc-weaver-summit-native-route"]}


func _run() -> void:
	var a := OS.get_cmdline_user_args(); into = "res://assets/models/dungeons/gate_rock/"
	if a.size() > 1 and a[1] == "ground":
		var high: Resource = load("res://assets/land/high_mountain.res"); var falls = load("res://scripts/world/falls_land.gd"); falls.land(); var all := {}
		for n: String in GATES:
			var pose: Transform3D = load("res://scripts/dungeons/dungeon_catalog.gd").APPROVED_SITES[GATES[n][0]].surface_world_transform; var h := []; var spec: Array = load("res://scripts/dungeons/%s.gd" % GATES[n][1]).strata()
			for z in range(-24, 25): for x in range(-24, 25):
				var p := pose * Vector3(x * 0.5, 0, z * 0.5); h.append((falls.ground_y(p.x, p.z) if falls.covers(p.x, p.z) else high.land().g.height(p.x, p.z)) - pose.origin.y)
			var way := []
			for q: Vector3 in _points("res://tests/%s.json" % GATES[n][2]):
				var p: Vector3 = pose.affine_inverse() * q; if Vector2(p.x, p.z).length() < 14.0: way.append([p.x, p.y, p.z])
			all[n] = {"ground": h, "way": way, "boxes": spec.map(func(q): return [q[2].position.x, q[2].position.y, q[2].position.z, q[2].end.x, q[2].end.y, q[2].end.z, q[3]])}; print(n, " way ", way.size(), " ", way.slice(-4), " ground there ", h[24 * 49 + 24])
		f = FileAccess.open(a[0] + "/gates.json", FileAccess.WRITE); f.store_string(JSON.stringify(all)); f.close(); quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	for n: String in GATES:
		if not FileAccess.file_exists(a[0] + "/%s.bin" % n): continue
		f = FileAccess.open(a[0] + "/%s.bin" % n, FileAccess.READ)
		for m in [n, n + "_light"]: var g := _five(); var none := PackedFloat32Array(); none.resize(g[0].size()); _keep(m, _cut(g, 400.0, none))
		_keep_solid(n + "_solid", _five())
	print("kept"); quit()


static func _points(path: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(path)).route.map(func(t):
		var q := str(t).trim_prefix("(").trim_suffix(")").split(","); return Vector3(float(q[0]), float(q[1]), float(q[2])))
