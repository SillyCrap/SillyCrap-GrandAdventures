extends Node3D
## A fire, with its light. For a hearth, a brazier, a stove with the door open.
##   add_child(Fire.make(0.7, 0.6))           this wide, this high, metres; put logs under it yourself
##   fire.strength = 0.3                      embers .. 1.0
## The light flickers; nothing runs when nobody can see it. Smoke's another matter: smoke_plume.gd.

static var _mesh: QuadMesh
var strength := 1.0:
	set(v):
		strength = v
		for c in cards: (c.material_override as ShaderMaterial).set_shader_parameter("strength", v)
		if light: light.light_energy = bright * v
var cards: Array[MeshInstance3D] = []
var light: OmniLight3D
var bright := 1.7
var _t := 0.0


static func make(wide := 0.7, high := 0.6, reach := 6.0) -> Node3D:
	var f = load("res://scripts/props/fire.gd").new(); f.name = "Fire"; f._t = randf() * 9.0
	if _mesh == null: _mesh = QuadMesh.new(); _mesh.size = Vector2.ONE; _mesh.center_offset = Vector3(0, 0.5, 0)
	for k in 3:
		var m := MeshInstance3D.new(); m.mesh = _mesh; var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/fire.gdshader"); mat.set_shader_parameter("billow", load("res://assets/textures/weather/weather.png")); mat.set_shader_parameter("when", 3.7 * k + randf()); m.material_override = mat
		m.scale = Vector3(wide, high, wide) * [1.0, 0.72, 0.62][k]; m.position = Vector3([0.0, -0.24, 0.22][k] * wide, 0, [0.0, 0.05, -0.04][k]); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 45.0; f.add_child(m); f.cards.append(m)
	f.light = OmniLight3D.new(); f.light.light_color = Color(1.0, 0.56, 0.24); f.light.omni_range = reach; f.light.light_energy = f.bright; f.light.position = Vector3(0, high * 0.7, wide * 0.6); f.light.distance_fade_enabled = true; f.light.distance_fade_begin = 26.0; f.light.distance_fade_length = 8.0; f.add_child(f.light)
	var see := VisibleOnScreenEnabler3D.new(); see.aabb = AABB(Vector3(-reach, -1, -reach) * 0.5, Vector3(reach, 3, reach)); f.add_child(see)
	return f


func _process(dt: float) -> void:
	_t += dt; light.light_energy = bright * strength * (1.0 + 0.10 * sin(_t * 5.3) + 0.07 * sin(_t * 11.7 + 0.5) + 0.05 * sin(_t * 23.0))
