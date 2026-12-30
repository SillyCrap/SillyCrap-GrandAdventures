extends RefCounted
## Any model, as if somebody had carved it out of pale stone a very long time ago (shaders/petrified.gdshader): what's drawn on its skin is cut into it, and there's moss on top.
##   load("res://scripts/world/old_stone.gd").carve(model)      moss 0.3 (how much of it)      dice 0.0 (so that two of them aren't the same)      far 120.0


static func carve(model: Node3D, moss := 0.3, dice := 0.0, far := 120.0) -> void:
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var stone := ShaderMaterial.new(); stone.shader = load("res://shaders/petrified.gdshader"); var was := m.get_active_material(0) as BaseMaterial3D
		stone.set_shader_parameter("close", load("res://assets/textures/land/close.webp")); stone.set_shader_parameter("close_n", load("res://assets/textures/land/close_n.webp")); stone.set_shader_parameter("moss", moss); stone.set_shader_parameter("dice", dice)
		if was and was.albedo_texture: stone.set_shader_parameter("own", was.albedo_texture); stone.set_shader_parameter("drawn", 0.85)
		m.material_override = stone; m.visibility_range_end = far
	for ap in model.find_children("*", "AnimationPlayer", true, false): ap.stop()


## Somebody sitting, carved out of one stone, light enough to have a row of them (tools/land/cut_stone_figures.gd): "goat" or "turtle" ("goat_big": the same with everything on him, for a very big one).
##   load("res://scripts/world/old_stone.gd").figure(parent, "goat", foot, turn, 1.2, {"moss": 0.4, "snow": 0.7, "dice": 0.3, "tilt": Vector2(0.05, 0.0), "pale": 0.35, "soft": 1.0})      [turn] radians, [tall] metres. You can bump into it.
static var _hulls := {}
static func figure(parent: Node, who: String, foot: Vector3, turn: float, tall: float, o := {}) -> StaticBody3D:
	var b := StaticBody3D.new(); b.name = o.get("name", "Stone" + who.capitalize()); b.position = foot; var tilt: Vector2 = o.get("tilt", Vector2.ZERO); b.basis = Basis(Vector3.UP, turn) * Basis(Vector3(tilt.y, 0, tilt.x).normalized() if tilt.length() > 0.001 else Vector3.RIGHT, tilt.length()); parent.add_child(b)
	var skin := ShaderMaterial.new(); skin.shader = load("res://shaders/petrified.gdshader"); skin.set_shader_parameter("close", load("res://assets/textures/land/close.webp")); skin.set_shader_parameter("close_n", load("res://assets/textures/land/close_n.webp"))
	skin.set_shader_parameter("moss", o.get("moss", 0.35)); skin.set_shader_parameter("dice", o.get("dice", 0.0)); skin.set_shader_parameter("soft", o.get("soft", 0.0)); skin.set_shader_parameter("inked", 0.85); skin.set_shader_parameter("snowed", o.get("snow", 0.0)); skin.set_shader_parameter("darker", o.get("pale", 0.35)); var fine = load("res://scripts/visual/how_fine.gd"); var gone: float = (3.0 if fine.lite else 7.0) * tall + 2.0; var far: float = o.get("far", 34.0 * tall + 20.0)
	for k in 2:
		var m := MeshInstance3D.new(); m.name = ["Near", "Far"][k]; m.mesh = load("res://assets/models/stone/%s%s.res" % [who, ["", "_light"][k]]); m.material_override = skin; m.scale = Vector3.ONE * tall; m.visibility_range_begin = gone if k else 0.0; m.visibility_range_end = far if k else gone; b.add_child(m)
	if not _hulls.has(who): _hulls[who] = (load("res://assets/models/stone/%s_light.res" % who) as Mesh).create_convex_shape(true, true)
	var c := CollisionShape3D.new(); var hull := ConvexPolygonShape3D.new(); hull.points = PackedVector3Array(Array((_hulls[who] as ConvexPolygonShape3D).points).map(func(p): return p * tall)); c.shape = hull; b.add_child(c); return b
