extends CPUParticles3D
class_name Smoke
## Soft smoke (chimneys, incense, campfires) that rises and leans over with the wind.
## Smoke and warm embers; campfires use a lighter, staggered spark layer.

const VAPOR := preload("res://shaders/spatial_vapor.gdshader")
static var _volume_mesh: BoxMesh
var _volume: MeshInstance3D
var _volume_material: ShaderMaterial
var _wind_clock := 0.0
var _exhale_age := 0.0

var kind := "chimney"
var lift := 1.0


func build(at: Vector3, k := "chimney") -> Smoke:
	kind = k
	position = at
	if kind in ["chimney", "campfire", "incense", "summit_campfire", "kiln", "exhale"]:
		_build_volume()
		return self
	local_coords = false
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var alpha := clampf(1.0 - d * d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, alpha))
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var ramp := Gradient.new()
	var grow := Curve.new()
	match kind:
		"campfire_sparks":
			amount = 17; lifetime = 1.18; q.size = Vector2(0.027, 0.067)
			lifetime_randomness = 0.51
			emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			emission_box_extents = Vector3(0.30, 0.05, 0.22)
			initial_velocity_min = 1.12; initial_velocity_max = 2.35; lift = 0.38
			angle_min = -25.0; angle_max = 25.0
			angular_velocity_min = -18; angular_velocity_max = 18
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			ramp.offsets = PackedFloat32Array([0.0, 0.11, 0.38, 0.66, 1.0])
			ramp.colors = PackedColorArray([Color(1.0, 0.76, 0.31, 0), Color(1.0, 0.83, 0.47, 0.95), Color(1.0, 0.52, 0.14, 0.68), Color(0.97, 0.23, 0.055, 0.49), Color(0.65, 0.09, 0.01, 0)])
			grow.add_point(Vector2(0, 0.87)); grow.add_point(Vector2(0.43, 0.69)); grow.add_point(Vector2(1, 0.13))
			spread = 28
		"embers":
			amount = 24; lifetime = 1.8; q.size = Vector2(0.05, 0.05)
			initial_velocity_min = 1.2; initial_velocity_max = 2.6; lift = 1.4
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			ramp.set_color(0, Color(1.0, 0.8, 0.3, 1.0)); ramp.add_point(0.5, Color(1.0, 0.4, 0.1, 0.9)); ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 0.1, 0.0, 0.0))
			grow.add_point(Vector2(0, 1.0)); grow.add_point(Vector2(1, 0.3))
			spread = 25
	q.material = mat
	mesh = q
	color_ramp = ramp
	scale_amount_curve = grow
	direction = Vector3.UP
	return self


func _build_volume() -> void:
	emitting = false
	if _volume_mesh == null:
		_volume_mesh = BoxMesh.new()
		_volume_mesh.size = Vector3.ONE
	var extent := Vector3(2.8, 5.2, 2.8)
	var shade := Color("#68727d")
	var tint := Color("#d8dbe0")
	var strength := 3.0
	var speed := 1.55
	var distance := 56.0
	match kind:
		"kiln":
			extent = Vector3(4.5,7.2,4.5)
			shade = Color("#504339")
			tint = Color("#baa68f")
			strength = 2.8
			speed = 1.2
			distance = 76.0
		"exhale":
			extent = Vector3(.68,1.38,.68)
			shade = Color("#a08c75")
			tint = Color("#e0d7bc")
			strength = 0.0
			speed = 3.3
			distance = 19.0
		"incense":
			extent = Vector3(.64, 2.0, .64)
			shade = Color("#88808b")
			tint = Color("#dbd3e2")
			strength = 2.5
			speed = 2.0
			distance = 18.0
		"campfire", "summit_campfire":
			extent = Vector3(1.42, 2.65, 1.42)
			shade = Color("#6f6f74")
			tint = Color("#c5c3c4")
			strength = 1.76
			speed = 1.4
			distance = 34.0
			if kind == "summit_campfire":
				speed = .95
				distance = 39.0
	_volume_material = ShaderMaterial.new()
	_volume_material.shader = VAPOR
	_volume_material.set_shader_parameter("shade",shade)
	_volume_material.set_shader_parameter("light_tint",tint)
	_volume_material.set_shader_parameter("density",strength)
	_volume_material.set_shader_parameter("rise",speed)
	_volume_material.set_shader_parameter("view_end",distance)
	_volume = MeshInstance3D.new()
	_volume.name = "VaporVolume"
	_volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_volume.mesh = _volume_mesh
	_volume.material_override = _volume_material
	_volume.visibility_range_end = distance
	_volume.scale = extent
	_volume.position.y = extent.y * .5 - .025
	add_child(_volume)


func _ready() -> void:
	if _volume_material != null:
		_volume_material.set_shader_parameter("seed",fposmod(global_position.dot(Vector3(1.37,2.51,.79)),61.0))
		# Static volumes use the local breeze and only poll eight times a second.
		_wind_clock = .13


func _process(dt: float) -> void:
	if _volume != null:
		if kind == "exhale":
			_exhale_age += dt
			if _exhale_age >= 2.35:
				queue_free()
				return
			var travel := smoothstep(0.0,1.0,_exhale_age)
			var swell := lerpf(.22,1.0,travel)
			_volume.scale = Vector3(.68,1.38,.68)*swell
			_volume.position.y = .69*swell + _exhale_age*.24
			var alpha := smoothstep(0.0,.18,_exhale_age)*(1.0-smoothstep(.62,2.35,_exhale_age))
			_volume_material.set_shader_parameter("density",2.6*alpha)
		_wind_clock += dt
		if _wind_clock < .125:
			return
		_wind_clock = 0.0
		var wind = get_node_or_null("/root/Wind")
		var breeze: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
		var local_breeze := global_basis.orthonormalized().inverse() * breeze
		_volume_material.set_shader_parameter("drift", Vector2(local_breeze.x,local_breeze.z).limit_length(3.0)*.087)
		return
	var wind = get_node_or_null("/root/Wind")
	var w: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
	var t := Time.get_ticks_msec() / 1000.0
	var curl := Vector3(sin(t * 1.7), 0, cos(t * 1.3)) * .1
	gravity = Vector3(0, lift, 0) + w * .52 + curl
