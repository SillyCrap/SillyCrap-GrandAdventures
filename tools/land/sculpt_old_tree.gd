extends "res://tools/land/sculpt_bowl.gd"
## Takes in what sculpt_old_tree.py has made, and puts the leaves on: assets/models/old_trees/<name>.res (scripts/land/old_trees.gd puts them up)
##   godot --headless --path . --script res://tools/land/sculpt_old_tree.gd -- DIR [name ...]
const NAMES := ["grandfather", "elder", "leaner", "gate"]
const P := preload("res://scripts/land/plants.gd")


func _run() -> void:
	var a := OS.get_cmdline_user_args(); into = "res://assets/models/old_trees/"; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	for n: String in (a.slice(1) if a.size() > 1 else NAMES):
		if not FileAccess.file_exists(a[0] + "/%s.bin" % n): continue
		f = FileAccess.open(a[0] + "/%s.bin" % n, FileAccess.READ); var all := Resource.new(); all.resource_name = n; var it: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0] + "/%s.json" % n))
		all.set_meta("wood", _wood(_five())); all.set_meta("wood_light", _wood(_five())); _keep_solid(n + "_solid", _five()); all.set_meta("solid", into + n + "_solid.res")
		var seed_ := NAMES.find(n) + 1
		for plain in [false, true]: var k := "_light" if plain else ""; all.set_meta("crown" + k, _crown(it, seed_, plain)); all.set_meta("twigs" + k, _twigs(it, seed_, plain))
		all.set_meta("hang", it.hang.map(func(q): return [Vector3(q[0], q[1], q[2]), float(q[3])])); all.set_meta("tall", float(it.tall)); all.set_meta("tips", it.tips.map(func(q): return Vector3(q[0], q[1], q[2])))
		if it.hollow.size() == 5: all.set_meta("hollow", [Vector3(it.hollow[0], it.hollow[1], it.hollow[2]), float(it.hollow[3]), float(it.hollow[4])])
		ResourceSaver.save(all, into + n + ".res", ResourceSaver.FLAG_COMPRESS); print("TREE ", n, " wood ", _many(all.get_meta("wood")), "/", _many(all.get_meta("wood_light")), " leaves ", _many(all.get_meta("crown")), "/", _many(all.get_meta("crown_light")), " twigs ", _many(all.get_meta("twigs")), "/", _many(all.get_meta("twigs_light")), "  ", FileAccess.get_file_as_bytes(into + n + ".res").size() / 1024, " kB")
	quit()


static func _many(m: ArrayMesh) -> int: return m.surface_get_array_index_len(0) / 3


func _wood(g: Array) -> ArrayMesh:
	var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = g[0]; q[Mesh.ARRAY_NORMAL] = g[1]; q[Mesh.ARRAY_COLOR] = g[2]; q[Mesh.ARRAY_TEX_UV] = g[3]; q[Mesh.ARRAY_INDEX] = g[4]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q, [], {}, 0); return m


## The leaves: a cloud of sprays round the end of every arm, light on the outside, dark in under. Drawn green; the sheet has the same squares in gold and in red.
func _crown(it: Dictionary, seed_: int, plain: bool) -> ArrayMesh:
	var p := P.Pen.new(seed_ + 500, it.tall); var r: RandomNumberGenerator = p.r; var mid := Vector3(it.mid[0], it.mid[1] + 1.2, it.mid[2]); p.heart = mid; var far := 0.0; for q in it.tips: far = maxf(far, Vector3(q[0], q[1], q[2]).distance_to(mid))
	for q in it.tips:
		var at := Vector3(q[0], q[1], q[2]); var way := Vector3(q[3], q[4], q[5]); var out := (at - mid).normalized(); var how: float = at.distance_to(mid) / far; var many := (2 if r.randf() < 0.3 else 1) if plain else 4
		for k in many:
			var b := r.randf() * TAU; var w := (Vector3(cos(b), r.randf_range(-0.25, 0.75), sin(b)) * 0.9 + out * 0.55 + way * 0.35).normalized(); var size: float = r.randf_range(1.35, 2.05) * q[6] * (1.62 if plain else 1.12); var lit := clampf(0.60 + 0.34 * how + 0.24 * out.y + r.randf_range(-0.10, 0.14), 0.52, 1.0)
			p.spray(P.PAD if lit > 0.72 else P.LEAFY, at + Vector3(r.randf_range(-0.45, 0.45), r.randf_range(-0.25, 0.40), r.randf_range(-0.45, 0.45)) - w * size * 0.30, w, (Vector3(r.randfn(), 1.5, r.randfn()) + out * 0.6).normalized(), size, size * 1.02, 0.35, 0.32, 1 if plain else 2, Color(lit, lit, lit * 0.98))
	return p.done()


## What the leaves are on, and the moss that hangs off the boughs.
func _twigs(it: Dictionary, seed_: int, plain: bool) -> ArrayMesh:
	var p := P.Pen.new(seed_ + 700, it.tall); var r: RandomNumberGenerator = p.r
	for i in it.tips.size():
		var q: Array = it.tips[i]; if plain and i % 3: continue
		var at := Vector3(q[0], q[1], q[2]); var way := Vector3(q[3], q[4], q[5])
		for k in (1 if plain else 2): p.wood(P._line(at - way * 0.25, way + Vector3(r.randf_range(-0.9, 0.9), r.randf_range(-0.2, 0.7), r.randf_range(-0.9, 0.9)), r.randf_range(0.7, 1.25), 3, r, 0.16, 0.1), 0.045, 0.010, 3, Color(0.80, 0.76, 0.72))
	for q in it.hang:
		var at := Vector3(q[0], q[1], q[2]); var rad: float = q[3]
		for k in (1 if plain else 2):
			var b := r.randf() * TAU; var long := r.randf_range(0.9, 1.9); var side := Vector3(cos(b), 0, sin(b)); var from := at + side * rad * 0.2 - Vector3.UP * rad * 0.55
			p.heart = Vector3.INF; p.spray(P.TWIGS, from - Vector3.UP * long, Vector3.UP, side, long, r.randf_range(0.9, 1.5), 0.0, 0.18, 2, Color(0.9, 0.95, 0.85))      # (square 6 of the old trees' sheet)
	return p.done()
