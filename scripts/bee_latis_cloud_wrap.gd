extends MeshInstance3D
## Visual sky only. Does not replace the world Environment or add lights,
## collision, triggers, or a viewport. Each camera gates itself in the shader.

const HONEY_SKY := preload("res://shaders/bee_latis_cloud_wrap.gdshader")

func _ready() -> void:
	var city := get_parent() as Node3D
	assert(city != null)
	var backdrop := QuadMesh.new()
	backdrop.size = Vector2(2.0,2.0)
	mesh = backdrop
	custom_aabb=AABB(Vector3.ONE*(-340.0),Vector3.ONE*680.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var noise := FastNoiseLite.new()
	noise.seed = 20261221
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.015
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	var grain := NoiseTexture2D.new()
	grain.width = 512
	grain.height = 512
	grain.seamless = true
	grain.noise = noise
	var material := ShaderMaterial.new()
	material.shader = HONEY_SKY
	material.set_shader_parameter(&"city_origin", city.global_position)
	material.set_shader_parameter(&"city_forward", (-city.global_basis.z).normalized())
	material.set_shader_parameter(&"billow", grain)
	material_override = material
