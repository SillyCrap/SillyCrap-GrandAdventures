extends Area3D
class_name Campfire
## A campfire: the last fire each player passes is their checkpoint.

var lit := false
var flame: CPUParticles3D
var light: OmniLight3D
var core: MeshInstance3D
var coals: MultiMeshInstance3D
var sparks: Smoke
var _ash: Smoke
var use_summit_wisp := false
# Optional five world-space floor/clearance-surveyed character root points.
var seat_pads := PackedVector3Array():
	set(value):
		seat_pads = value
		if is_inside_tree() and not seat_pads.is_empty():
			Game.register_checkpoint_pads(checkpoint_position(),seat_pads)
var _checkpoint_pending: Array[Pet] = []
var _burn_in := 0.0
var _phase := 0.0
static var _flame_texture: Texture2D
static var _core_material: ShaderMaterial
static var _coal_mesh: SphereMesh
static var _hot_coal_mesh: SphereMesh

const CORE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never, fog_disabled;

instance uniform float burn = 0.0;
instance uniform float seed = 0.0;
instance uniform float drift = 0.0;

void vertex() {
	// Stay upright as the camera orbits instead of tilting the base out of the logs.
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 front = cross(right, vec3(0.0, 1.0, 0.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0),
		vec4(front, 0.0), MODEL_MATRIX[3]);
}

float tongue(float x, float y, float center, float width, float height, float t, float sway) {
	float h = clamp(y / height, 0.0, 1.0);
	float curl = h * h * (0.20 * sin(t - h * 4.8) + sway);
	float lobe_width = width * (0.92 + 0.21 * sin(3.14 * h)) * pow(max(0.01, 1.0 - h), 0.72);
	float distance = abs(x - center - curl) / max(lobe_width, 0.002);
	float contour = 1.0 - smoothstep(0.65, 1.06, distance);
	return contour * (1.0 - smoothstep(0.88, 1.0, h));
}

void fragment() {
	float t = TIME * 5.8 + seed;
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float sway = clamp(drift, -0.45, 0.45);
	float base = tongue(x, y, 0.0, 0.67, 0.48 + 0.07 * sin(t), t, sway);
	float center = tongue(x, y, 0.06, 0.35, 0.90 + 0.07 * sin(t * 1.19), t * 1.15, sway);
	float left = tongue(x, y, -0.39, 0.26, 0.67 + 0.12 * cos(t * 1.32), t * 1.37 + 1.2, sway);
	float right = tongue(x, y, 0.37, 0.33, 0.75 + 0.10 * sin(t * 1.53 + 1.6), t * 1.32 - 0.8, sway);
	float shape = max(max(base, center), max(left, right));
	float hot = smoothstep(0.05, 0.58, shape) * (1.0 - smoothstep(0.15, 0.86, y));
	float wave = 0.91 + 0.09 * sin(7.0 * x - 8.5 * y + t);
	vec3 edge = mix(vec3(1.0, 0.31, 0.048), vec3(0.81, 0.045, 0.012), smoothstep(0.45, 1.0, y));
	vec3 body = mix(edge, vec3(1.0, 0.72, 0.20), clamp(hot * 1.25, 0.0, 1.0));
	ALBEDO = mix(body, vec3(1.0, 0.91, 0.48), (1.0 - smoothstep(0.01, 0.34, y)) * hot * 0.70) * wave;
	ALPHA = shape * smoothstep(0.005, 0.14, y) * burn;
}
"""



func build(at: Vector3, pass_radius := 0.0) -> Campfire:
	position = at
	_phase = fposmod(at.x * 0.37 + at.z * 0.23, TAU)
	set_process(false)
	var col := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(3, 3, 4)
	if pass_radius > 0.0:
		b.size = Vector3(pass_radius*2.0,3.0,pass_radius*2.0)
	col.shape = b; col.position.y = 1.5
	add_child(col)
	for k in 4:                                                  # logs
		var l := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 0.09; m.bottom_radius = 0.09; m.height = 1.0
		m.material = Mats.fiber_finish(false)
		l.mesh = m; l.rotation = Vector3(deg_to_rad(80), k * PI / 4.0, 0); l.position.y = 0.1
		add_child(l)
	add_child(_coal_layer(false))
	coals = _coal_layer(true)
	coals.hide()
	add_child(coals)
	core = _make_core()
	add_child(core)
	flame = _flame_tips()
	add_child(flame)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.60, 0.27)
	light.omni_range = 5.5
	light.omni_attenuation = 1.65
	light.light_energy = 0.0
	light.position.y = 0.58
	add_child(light)
	body_entered.connect(_on_body)
	body_exited.connect(_on_exit)
	return self


func _ready() -> void:
	set_physics_process(false)
	if not seat_pads.is_empty():
		Game.register_checkpoint_pads(checkpoint_position(),seat_pads)


func _coal_layer(hot: bool) -> MultiMeshInstance3D:
	# Low irregular chunks under the existing logs. Two instanced draws per fire,
	# no extra point lights or particle emitters.
	var mesh: SphereMesh = _hot_coal_mesh if hot else _coal_mesh
	if mesh == null:
		mesh = SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 7
		mesh.rings = 3
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.96
		if hot:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = mat
		if hot:
			_hot_coal_mesh = mesh
		else:
			_coal_mesh = mesh
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = 12 if hot else 25
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_phase * 97.0) + (2063 if hot else 4017)
	for i in batch.instance_count:
		var bearing := i * 2.39996 + rng.randf_range(-0.17, 0.17)
		var spread := sqrt((float(i) + 0.6) / float(batch.instance_count))
		var xz := Vector2(cos(bearing) * 0.53, sin(bearing) * 0.39) * spread
		var dims := Vector3(rng.randf_range(0.019, 0.052), rng.randf_range(0.008, 0.015), rng.randf_range(0.015, 0.037)) if hot else Vector3(rng.randf_range(0.046, 0.108), rng.randf_range(0.019, 0.042), rng.randf_range(0.050, 0.098))
		var pivot := Vector3(xz.x, (0.076 if hot else 0.035) + rng.randf_range(-0.008, 0.018), xz.y)
		var variation := rng.randf()
		var tint := Color(0.37, 0.035, 0.018).lerp(Color(1.0, 0.27, 0.045), pow(variation, 1.5)) if hot else Color(0.054, 0.044, 0.039).lerp(Color(0.18, 0.12, 0.086), variation)
		batch.set_instance_transform(i, Transform3D(Basis(Vector3.UP, bearing) * Basis.from_scale(dims), pivot))
		batch.set_instance_color(i, tint)
	var instanced := MultiMeshInstance3D.new()
	instanced.name = "CoalGlow" if hot else "CharcoalBed"
	instanced.multimesh = batch
	instanced.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instanced


func _make_core() -> MeshInstance3D:
	if _core_material == null:
		var shader := Shader.new()
		shader.code = CORE_SHADER
		_core_material = ShaderMaterial.new()
		_core_material.shader = shader
	var plane := QuadMesh.new()
	plane.size = Vector2(1.28, 1.45)
	plane.material = _core_material
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.position.y = 0.82
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin = 1.5
	mesh.sorting_offset = -0.12
	mesh.set_instance_shader_parameter("seed", _phase * 2.0)
	mesh.hide()
	return mesh


static func _flame_sprite() -> Texture2D:
	if _flame_texture != null:
		return _flame_texture
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var h := 1.0 - (float(y) + 0.5) / 64.0
		var width := 0.51 * pow(1.0 - h, 0.82) * (0.62 + 0.38 * sin(h * PI))
		var bend := 0.22 * h * h + 0.085 * sin(h * 5.6)
		for x in 48:
			var u := 2.0 * (float(x) + 0.5) / 48.0 - 1.0
			var edge := absf(u - bend) / maxf(width, 0.01)
			var alpha := (1.0 - smoothstep(0.37, 1.0, edge)) * smoothstep(0.0, 0.15, h)
			alpha *= 1.0 - smoothstep(0.76, 0.99, h)
			img.set_pixel(x, y, Color(1.0, lerpf(0.91, 0.65, h), lerpf(0.70, 0.25, h), alpha))
	_flame_texture = ImageTexture.create_from_image(img)
	return _flame_texture


static func _flame_tips() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.58
	p.lifetime_randomness = 0.38
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.19, 0.09, 0.15)
	p.direction = Vector3.UP
	p.spread = 16.0
	p.initial_velocity_min = 0.46
	p.initial_velocity_max = 0.85
	p.gravity = Vector3(0, 0.62, 0)
	p.angle_min = -30.0
	p.angle_max = 28.0
	p.angular_velocity_min = -43.0
	p.angular_velocity_max = 45.0
	p.scale_amount_min = 0.58
	p.scale_amount_max = 1.10
	var shape := Curve.new()
	shape.add_point(Vector2(0, 0.67))
	shape.add_point(Vector2(0.22, 0.91))
	shape.add_point(Vector2(0.83, 0.41))
	shape.add_point(Vector2(1, 0.06))
	p.scale_amount_curve = shape
	var quad := QuadMesh.new()
	quad.size = Vector2(0.47, 0.66)
	var finish := StandardMaterial3D.new()
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	finish.vertex_color_use_as_albedo = true
	finish.albedo_texture = _flame_sprite()
	finish.disable_receive_shadows = true
	quad.material = finish
	p.mesh = quad
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.51, 0.83, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.58, 0.17, 0), Color(1, 0.53, 0.16, 0.50), Color(1, 0.27, 0.075, 0.42), Color(0.72, 0.13, 0.026, 0.12), Color(0.46, 0.055, 0.012, 0)])
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 0.74
	return p


func _process(delta: float) -> void:
	_burn_in = minf(_burn_in + delta / 0.55, 1.0)
	_phase += delta
	var pulse := sin(_phase * 7.3) * 0.16 + sin(_phase * 15.1 + 0.9) * 0.085
	var ignition := smoothstep(0.0, 1.0, _burn_in)
	light.light_energy = ignition * (1.93 + pulse)
	var wind = get_node_or_null("/root/Wind")
	var breeze: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
	breeze.y = 0.0
	breeze = breeze.limit_length(3.0)
	flame.gravity = Vector3(0.0, 0.66, 0.0) + breeze * 0.48
	core.set_instance_shader_parameter("burn", ignition)
	var camera := get_viewport().get_camera_3d()
	var crosswind := breeze.dot(camera.global_transform.basis.x) if camera else breeze.x
	core.set_instance_shader_parameter("drift", crosswind * 0.12)



func light_up() -> void:
	if lit:
		return
	lit = true
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.loop_at("fire_loop", self, -4.0)                         # crackling
	core.show()
	coals.show()
	flame.emitting = true
	sparks = Smoke.new().build(Vector3(0, 0.43, 0), "campfire_sparks")
	add_child(sparks)
	_ash = Smoke.new().build(Vector3(0, 1.08, 0), "summit_campfire" if use_summit_wisp else "campfire")
	add_child(_ash)
	set_process(true)


func checkpoint_position() -> Vector3:
	return global_position + Vector3(0, 0.5, 0)


func _on_body(b: Node) -> void:
	if not b is Pet or not b.controlled or b.puppet:
		return
	var pet := b as Pet
	if pet.can_return_to_checkpoint():
		_activate_checkpoint(pet)
	elif not _checkpoint_pending.has(pet):
		# If the ferry or cart puts the player inside the trigger before
		# returning their controls, bank the arrival once they are released.
		_checkpoint_pending.append(pet)
		set_physics_process(true)


func _on_exit(b: Node) -> void:
	if b is Pet:
		_checkpoint_pending.erase(b)
		if _checkpoint_pending.is_empty():
			set_physics_process(false)


func _physics_process(_delta: float) -> void:
	for i in range(_checkpoint_pending.size()-1,-1,-1):
		var pet := _checkpoint_pending[i]
		if not is_instance_valid(pet) or not pet.controlled or pet.puppet:
			_checkpoint_pending.remove_at(i)
		elif pet.can_return_to_checkpoint():
			_checkpoint_pending.remove_at(i)
			if overlaps_body(pet):
				_activate_checkpoint(pet)
	if _checkpoint_pending.is_empty():
		set_physics_process(false)


func _activate_checkpoint(pet: Pet) -> void:
	Game.set_checkpoint(checkpoint_position(),Game.input_slot(pet.prefix))
	# Only first arrival at this fire plays the ignition/chatter again.
	if not lit:
		light_up()
		pet.play_sound("hello")
		pet.event.emit("campfire")
