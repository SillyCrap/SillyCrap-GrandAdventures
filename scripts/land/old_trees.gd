extends RefCounted
## The oldest trees there are: as thick as a house, their roots standing up out of the ground like walls. Sculpted by tools/land/sculpt_old_tree.py; four of them, each in green, gold or red.
##   load("res://scripts/land/old_trees.gd").put(parent, "grandfather", Transform3D(...), "gold")        what comes back is the body; its metas:
##   "hollow" [where, how wide, how high], "hang" [[a place under a bough, how thick it is there], ...], "tips", all where they are in the parent
const FINE := preload("res://scripts/visual/how_fine.gd")
const CLIMATE := preload("res://scripts/land/climate.gd")
const NAMES := ["grandfather", "elder", "leaner", "gate"]
const SHIFT := {"green": Vector2(0, 0), "gold": Vector2(-2, 0), "red": Vector2(-2, 1)}      # (on the sheet: tools/land/paint_old_leaves.py)
static var _leaves := {}
static var _barks := {}


static func put(parent: Node3D, which: String, at: Transform3D, leaf := "green", honey := 0.0, solid := true) -> StaticBody3D:
	var it: Resource = load("res://assets/models/old_trees/%s.res" % which); var body := StaticBody3D.new(); body.name = "OldTree_" + which; body.transform = at; body.add_to_group("land"); parent.add_child(body, true)
	var size := at.basis.get_scale().y; var glow := Vector4.ZERO; var here: Transform3D = parent.global_transform * at if parent.is_inside_tree() else at
	if it.has_meta("hollow"): var q: Array = it.get_meta("hollow"); body.set_meta("hollow", [at * q[0], q[1] * size, q[2] * size]); var g: Vector3 = here * (q[0] - Vector3(0, 0, 0.55)); glow = Vector4(g.x, g.y, g.z, honey)
	body.set_meta("hang", it.get_meta("hang").map(func(q): return [at * (q[0] as Vector3), q[1] * size])); body.set_meta("tips", it.get_meta("tips").map(func(q): return at * (q as Vector3)))
	var cold := CLIMATE.cold(here.origin.x, here.origin.z, here.origin.y); var snow := smoothstep(0.42, 0.98, cold) * 0.62; var dice := fposmod(here.origin.x * 0.37 + here.origin.z * 0.61, 1.0)
	for light: bool in ([true] if FINE.lite else [false, true]):
		var k := "_light" if light else ""; var m := MeshInstance3D.new(); m.mesh = it.get_meta("wood" + k); m.material_override = bark(glow); body.add_child(m); var parts: Array[GeometryInstance3D] = [m]
		for n in ["crown", "twigs"]:
			var g := MultiMeshInstance3D.new(); g.multimesh = load("res://scripts/land/dress.gd").many(it.get_meta(n + k), PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 1, 1, 1, dice, snow if n == "crown" else 0.0, 0.0, 0.86])); g.material_override = leaves(leaf if n == "crown" else "green"); body.add_child(g); parts.append(g)
		if not FINE.lite:
			for g in parts:
				if light: g.visibility_range_begin = 48.0; g.visibility_range_begin_margin = 0.0
				else: g.visibility_range_end = 48.0
	if solid: var c := CollisionShape3D.new(); c.shape = load(it.get_meta("solid")); body.add_child(c)
	return body


static func leaves(leaf := "green") -> ShaderMaterial:
	if not _leaves.has(leaf):
		var m: ShaderMaterial = load("res://scripts/land/plants.gd").paint().duplicate(); m.set_shader_parameter("leaves", load("res://assets/textures/land/old_leaves.webp")); m.set_shader_parameter("leaf_rows", 2.0); m.set_shader_parameter("branch_motion_radius", 2.4); m.set_shader_parameter("leaf_shift", SHIFT[leaf]); load("res://scripts/land/tread.gd").tell(m); _leaves[leaf] = m
	return _leaves[leaf]


static func bark(glow := Vector4.ZERO) -> ShaderMaterial:
	if not _barks.has(glow):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/old_tree.gdshader"); m.set_shader_parameter("honey", glow); m.set_shader_parameter("lite", 1.0 if FINE.lite else 0.0); CLIMATE.tell(m); _barks[glow] = m
		m.set_shader_parameter("bark", load("res://assets/textures/land/bark.webp")); m.set_shader_parameter("bark_lie", load("res://assets/textures/land/bark_n.webp")); for n in ["ground", "close"]: m.set_shader_parameter(n, load("res://assets/textures/land/%s.webp" % n))
	return _barks[glow]
