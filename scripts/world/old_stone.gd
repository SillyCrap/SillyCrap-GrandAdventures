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
