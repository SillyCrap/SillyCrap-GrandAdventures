extends RefCounted
## Queen chamber's turtle is the old painted character, not a prop rock.
## Reuse its UV art and normal/roughness maps, and layer wear only on the mesh.
## Invoke before mounting the court/textiles; no transforms or descendants are added.

const BREATH_RATE := 0.31 # radians/sec: ~20 s per breath; amplitudes stay owned by Valley
const ROLL_RATE := 0.18
const PITCH_RATE := 0.14

const DETAIL_NORMALS := [
	"res://assets/models/props/turtle_detail_normal.png",
	"res://assets/models/props/turtle_ultra_normal.png",
]

const SURFACE_RESPONSE := "res://assets/models/props/turtle_surface_response.png"

static var _shader: Shader
static var close_to := false           # (the finer model's got CUSTOM0: queen_cave.gd puts it on him first)

static func apply_to(turtle: Node3D) -> void:
	_apply_recursive(turtle)
	preload("res://scripts/visual/sleeping_turtle_motion.gd").attach(turtle)


static func _apply_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		if instance.mesh != null and instance.material_override == null:
			for i in instance.mesh.get_surface_count():
				var original := instance.get_active_material(i) as BaseMaterial3D
				if original and original.albedo_texture:
					instance.set_surface_override_material(i, _weathered(original))
	for child in node.get_children():
		_apply_recursive(child)


static func _weathered(original: BaseMaterial3D) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/old_turtle.gdshader")
	var result := ShaderMaterial.new()
	result.shader = _shader
	result.set_shader_parameter("close_to", close_to)
	if close_to: result.set_shader_parameter("made_of", load(SURFACE_RESPONSE))
	result.set_shader_parameter("painted_albedo", original.albedo_texture)
	result.set_shader_parameter("paint_multiplier", original.albedo_color)
	result.set_shader_parameter("base_roughness", original.roughness)
	GameGraphics.register_texture_detail(result, &"surface_response", null, PackedStringArray(["", SURFACE_RESPONSE]), SaveGame.get_setting("texture_detail"), &"surface_enabled")
	if original.normal_enabled and original.normal_texture:
		GameGraphics.register_texture_detail(result, &"painted_normal", original.normal_texture, PackedStringArray(DETAIL_NORMALS), SaveGame.get_setting("texture_detail"))
		result.set_shader_parameter("normal_strength", original.normal_scale)
	if original.roughness_texture:
		result.set_shader_parameter("painted_roughness", original.roughness_texture)
		var channel := Vector4.ZERO
		match original.roughness_texture_channel:
			BaseMaterial3D.TEXTURE_CHANNEL_RED: channel.x = 1.0
			BaseMaterial3D.TEXTURE_CHANNEL_GREEN: channel.y = 1.0
			BaseMaterial3D.TEXTURE_CHANNEL_BLUE: channel.z = 1.0
			BaseMaterial3D.TEXTURE_CHANNEL_ALPHA: channel.w = 1.0
			_: channel = Vector4(0.3333, 0.3333, 0.3333, 0.0)
		result.set_shader_parameter("roughness_channel", channel)
	return result
