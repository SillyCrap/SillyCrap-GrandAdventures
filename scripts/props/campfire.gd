extends Area3D
class_name Campfire
## A campfire: a checkpoint. Fall off the mountain and you're back here.

var lit := false
var flame: CPUParticles3D
var light: OmniLight3D
var tongues: CPUParticles3D
var _burn_in := 0.0
var _phase := 0.0
static var _flame_texture: Texture2D


func build(at: Vector3) -> Campfire:
	position = at
	_phase = fposmod(at.x * 0.37 + at.z * 0.23, TAU)
	set_process(false)
	var col := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(3, 3, 4)
	col.shape = b; col.position.y = 1.5
	add_child(col)
	for k in 4:                                                  # logs
		var l := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 0.09; m.bottom_radius = 0.09; m.height = 1.0
		m.material = Mats.fiber_finish(false)
		l.mesh = m; l.rotation = Vector3(deg_to_rad(80), k * PI / 4.0, 0); l.position.y = 0.1
		add_child(l)
	flame = _flame_layer(true)
	add_child(flame)
	tongues = _flame_layer(false)
	add_child(tongues)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.60, 0.27)
	light.omni_range = 5.5
	light.omni_attenuation = 1.65
	light.light_energy = 0.0
	light.position.y = 0.58
	add_child(light)
	body_entered.connect(_on_body)
	return self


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


static func _flame_layer(core: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 26 if core else 24
	p.lifetime = 0.62 if core else 0.92
	p.lifetime_randomness = 0.28
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.14, 0.045, 0.14) if core else Vector3(0.23, 0.06, 0.23)
	p.direction = Vector3.UP
	p.spread = 12.0 if core else 21.0
	p.initial_velocity_min = 0.49 if core else 0.72
	p.initial_velocity_max = 0.88 if core else 1.27
	p.gravity = Vector3(0, 0.75, 0)
	p.angle_min = -21.0
	p.angle_max = 16.0
	p.angular_velocity_min = -27.0
	p.angular_velocity_max = 25.0
	p.scale_amount_min = 0.72
	p.scale_amount_max = 1.16
	var shape := Curve.new()
	shape.add_point(Vector2(0, 0.56))
	shape.add_point(Vector2(0.24, 0.98))
	shape.add_point(Vector2(0.70, 0.72))
	shape.add_point(Vector2(1, 0.08))
	p.scale_amount_curve = shape
	var quad := QuadMesh.new()
	quad.size = Vector2(0.65, 0.72) if core else Vector2(0.80, 0.98)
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
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.43, 0.76, 1.0])
	if core:
		ramp.colors = PackedColorArray([Color(1, 0.77, 0.36, 0), Color(1, 0.91, 0.55, 0.82), Color(1, 0.67, 0.25, 0.72), Color(1, 0.30, 0.09, 0.41), Color(0.61, 0.12, 0.025, 0)])
	else:
		ramp.colors = PackedColorArray([Color(1, 0.46, 0.14, 0), Color(1, 0.54, 0.14, 0.68), Color(1, 0.31, 0.07, 0.61), Color(0.90, 0.15, 0.025, 0.28), Color(0.57, 0.07, 0.017, 0)])
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 0.24 if core else 0.28
	return p


func _process(delta: float) -> void:
	_burn_in = minf(_burn_in + delta / 0.55, 1.0)
	_phase += delta
	var pulse := sin(_phase * 7.3) * 0.16 + sin(_phase * 15.1 + 0.9) * 0.085
	light.light_energy = smoothstep(0.0, 1.0, _burn_in) * (1.93 + pulse)


func light_up() -> void:
	if lit:
		return
	lit = true
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.loop_at("fire_loop", self, -4.0)                         # crackling
	flame.emitting = true
	tongues.emitting = true
	add_child(Smoke.new().build(Vector3(0, 0.39, 0), "embers"))
	add_child(Smoke.new().build(Vector3(0, 1.02, 0), "campfire"))
	set_process(true)
	Game.set_checkpoint(global_position + Vector3(0, 0.5, 0))


func _on_body(b: Node) -> void:
	if b is Pet and not lit:
		light_up()
		(b as Pet).play_sound("hello")
		(b as Pet).event.emit("campfire")
