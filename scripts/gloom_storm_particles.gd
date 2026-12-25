extends RefCounted
## Render with Godot's CPU emitters so the same effects run in Compatibility.

static func updraft(root: Node3D, wind: Vector3, weather_scale: float, near: bool) -> void:
	var ash := _emitter("CraterAshUpdraft", 112 if near else 48, 14.0, false)
	ash.preprocess = 11.0
	ash.randomness = 0.68
	ash.lifetime_randomness = 0.24
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ash.emission_sphere_radius = 3.8 * weather_scale
	ash.direction = (Vector3.UP + wind * 0.69).normalized()
	ash.spread = 37.0
	ash.initial_velocity_min = 3.9 * weather_scale
	ash.initial_velocity_max = 8.0 * weather_scale
	ash.gravity = (wind * 0.41 + Vector3.DOWN * 0.53) * weather_scale
	ash.angular_velocity_min = -135.0
	ash.angular_velocity_max = 155.0
	ash.scale_amount_min = 0.43
	ash.scale_amount_max = 1.39
	ash.mesh = _quad(Vector2(0.61,0.40) * weather_scale, false)
	ash.color_ramp = _ramp(Color(0.75,0.69,0.63,0.87),Color(0.48,0.44,0.41),0.67)
	root.add_child(ash)
	# Preprocess simulates 330 steps immediately. Running it before the
	# detached world joins the tree asks for 330 invalid world transforms
	# and seeds the plume at the wrong origin. Keep the authored particle
	# count/preprocess and activate exactly once at its physical location.
	if ash.is_inside_tree():
		ash.set_deferred("emitting",true)
	else:
		ash.tree_entered.connect(_start_updraft.bind(ash),CONNECT_ONE_SHOT | CONNECT_DEFERRED)


static func _start_updraft(ash: CPUParticles3D) -> void:
	if is_instance_valid(ash) and ash.is_inside_tree():
		ash.emitting=true


static func dolphin_burst(root: Node3D) -> void:
	var p := _emitter("DolphinHaloSparks", 34, 0.76, true)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector3.DOWN * 4.5
	p.scale_amount_min = 0.37
	p.scale_amount_max = 1.4
	p.mesh = _quad(Vector2(0.68,0.29), true)
	p.color_ramp = _ramp(Color(1.0,0.99,0.94,0.95),Color(1.0,0.65,0.23),0.27)
	root.add_child(p)
	p.emitting = true


static func ground_arc(root: Node3D, at: Vector3, layers := 1) -> void:
	var p := _emitter("JadeImpactSparks", 18, 0.52, true)
	p.layers = layers
	p.direction = Vector3.UP
	p.spread = 69.0
	p.initial_velocity_min = 1.9
	p.initial_velocity_max = 7.7
	p.gravity = Vector3.DOWN * 9.0
	p.mesh = _quad(Vector2(0.25,0.12), true)
	p.color_ramp = _ramp(Color(0.62,1.0,0.85,0.96),Color(0.23,0.89,0.62),0.38)
	root.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.emitting = true


static func _emitter(label: String, count: int, life: float, burst: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = label
	p.emitting = false
	p.amount = count
	p.lifetime = life
	p.one_shot = burst
	p.explosiveness = 0.93 if burst else 0.0
	p.fixed_fps = 30
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _ramp(bright: Color, dark: Color, mid: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0,0.075,mid,1.0])
	g.colors = PackedColorArray([Color(bright,0.0),bright,Color(dark,bright.a*0.58),Color(dark,0.0)])
	return g


static var _chip: Texture2D


static func _quad(size: Vector2, spark: bool) -> QuadMesh:
	if _chip == null:
		var image := Image.create_empty(24,24,false,Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				var p := (Vector2(x,y)+Vector2.ONE*0.5)/12.0-Vector2.ONE
				var edge := 0.76 + sin(p.angle()*3.0+0.8)*0.11 + cos(p.angle()*5.0)*0.07
				image.set_pixel(x,y,Color(1,1,1,1.0-smoothstep(edge-0.18,edge,p.length())))
		_chip = ImageTexture.create_from_image(image)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _chip
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if spark:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = size
	q.material = mat
	return q
