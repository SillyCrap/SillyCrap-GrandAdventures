extends Node3D
class_name PetCamera
## A third-person camera behind one pet. The right stick (or Q/E, [ ]) turns it; when the player
## is moving and leaves the camera alone, it swings round behind the pet by itself. A spring arm keeps it
## from going through rock.

var target: Pet
## Only the camera someone's looking through steers its pet.
var active := true
var prefix := "p1_"
var yaw := 0.0
var pitch := -0.28
var distance := 5.0
var idle_look := 0.0
var shake_t := 0.0
var arm: SpringArm3D
var cam: Camera3D


func setup(t: Pet, player_prefix: String) -> PetCamera:
	target = t
	prefix = player_prefix
	arm = SpringArm3D.new()
	arm.spring_length = distance
	arm.margin = 0.3
	var probe := SphereShape3D.new(); probe.radius = 0.3
	arm.shape = probe
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 62.0
	arm.add_child(cam)
	_snowfall()
	return self


## Snow falling round this player wherever they go: big soft flakes close by, a fine haze further out,
## and every so often a gust that sends it all sideways.
var flakes: CPUParticles3D
var haze: CPUParticles3D
var gust_t := 0.0


var streamers: CPUParticles3D
var glints: CPUParticles3D


func _snowfall() -> void:
	flakes = _flakes(320, Vector3(14, 1, 14), 0.05, 1.4)
	haze = _flakes(700, Vector3(34, 1, 34), 0.025, 2.0)
	# powder blown along the ground: low, fast, faint
	streamers = _flakes(220, Vector3(16, 0.2, 16), 0.09, 0.2)
	streamers.position = Vector3(0, -1.2, 0)
	streamers.lifetime = 2.5
	streamers.preprocess = 2.5
	streamers.direction = Vector3(1, 0.05, 0)
	streamers.spread = 8
	# sparkles: tiny ice crystals hanging in the air, drifting slowly on the wind and twinkling as they turn
	glints = _flakes(150, Vector3(10, 3.5, 10), 0.045, 0.15)
	glints.position = Vector3(0, 0.6, 0)
	glints.lifetime = 5.0
	glints.preprocess = 5.0
	glints.spread = 180
	glints.initial_velocity_min = 0.02
	glints.initial_velocity_max = 0.15
	glints.damping_min = 0.4; glints.damping_max = 0.8
	var gm := glints.mesh.surface_get_material(0) as StandardMaterial3D
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = _sparkle_texture()
	var tw := Gradient.new()                                      # a twinkle or two in each crystal's life
	tw.set_color(0, Color(1, 1, 1, 0))
	tw.add_point(0.18, Color(1, 1, 1, 0.1)); tw.add_point(0.24, Color(1.0, 1.0, 0.95, 1.0)); tw.add_point(0.3, Color(1, 1, 1, 0.12))
	tw.add_point(0.62, Color(0.9, 0.95, 1.0, 0.1)); tw.add_point(0.68, Color(0.85, 0.95, 1.0, 1.0)); tw.add_point(0.75, Color(1, 1, 1, 0.1))
	tw.set_color(tw.get_point_count() - 1, Color(1, 1, 1, 0))
	glints.color_ramp = tw
	gm.vertex_color_use_as_albedo = true


func _flakes(n: int, box: Vector3, size: float, fall: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3(0, -1, 0)
	p.spread = 15
	p.initial_velocity_min = fall * 0.6
	p.initial_velocity_max = fall
	p.gravity = Vector3(0, -0.4, 0)
	p.damping_min = 0.2; p.damping_max = 0.6
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.5
	p.angular_velocity_min = -90; p.angular_velocity_max = 90
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(1, 1, 1, 0.85)
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	mat.albedo_texture = ImageTexture.create_from_image(img)
	q.material = mat
	p.mesh = q
	p.position = Vector3(0, 9, 0)
	add_child(p)
	return p


## A four-pointed star: the sparkle of an ice crystal catching the light.
func _sparkle_texture() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5)
			var core := clampf(1.0 - d.length() / 5.0, 0.0, 1.0)
			var rays := clampf(1.0 - absf(d.x) / 1.6, 0.0, 1.0) * clampf(1.0 - absf(d.y) / 15.5, 0.0, 1.0)
			rays = maxf(rays, clampf(1.0 - absf(d.y) / 1.6, 0.0, 1.0) * clampf(1.0 - absf(d.x) / 15.5, 0.0, 1.0))
			var a := clampf(core + rays * 0.8, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _gusts(_dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	if wind == null or flakes == null:
		return
	var w: Vector3 = wind.at(global_position)
	flakes.gravity = w * 0.35 + Vector3(0, -0.4, 0)                    # flakes ride the wind
	haze.gravity = w * 0.45 + Vector3(0, -0.3, 0)
	streamers.direction = Vector3(w.x, 0.04, w.z).normalized()
	streamers.initial_velocity_min = w.length() * 0.6
	streamers.initial_velocity_max = w.length() * 1.1
	streamers.gravity = w * 0.5
	glints.gravity = w * 0.12 + Vector3(0, -0.02, 0)                  # sparkles drift, slowly
	var g: float = wind.gust
	var mat := streamers.mesh.surface_get_material(0) as StandardMaterial3D
	if mat:
		mat.albedo_color.a = 0.2 + g * 0.55                              # the gusts whip up more


## Point at another pet (solo play, switching).
func follow(t: Pet) -> void:
	target = t
	yaw = atan2(-t.facing.x, -t.facing.z)


## A jolt (the shotgun going off).
func shake(seconds: float) -> void:
	shake_t = seconds


func snap() -> void:
	if target:
		global_position = target.global_position + Vector3(0, 1.3, 0)
		yaw = atan2(-target.facing.x, -target.facing.z)
		_apply()


func _process(dt: float) -> void:
	if target == null:
		return
	if not active:
		global_position = target.global_position + Vector3(0, 1.3, 0)
		return
	var look := Input.get_vector(prefix + "look_left", prefix + "look_right", prefix + "look_up", prefix + "look_down")
	if look.length() > 0.1:
		yaw -= look.x * 2.6 * dt
		pitch = clampf(pitch - look.y * 1.6 * dt, -1.1, 0.35)
		idle_look = 0.0
	else:
		idle_look += dt
	# moving and not steering the camera: ease round behind them
	var flat := Vector2(target.velocity.x, target.velocity.z)
	if idle_look > 0.8 and flat.length() > 2.0:
		var behind := atan2(-target.facing.x, -target.facing.z)
		yaw = lerp_angle(yaw, behind, minf(1.0, 1.4 * dt))
	var want := target.global_position + Vector3(0, 1.3, 0)
	global_position = global_position.lerp(want, minf(1.0, 10.0 * dt))
	_gusts(dt)
	_apply()
	target.view_yaw = yaw


func _apply() -> void:
	rotation = Vector3(pitch, yaw, 0)
	arm.spring_length = distance                 # the arm holds the camera back along +Z (closer if rock's in the way)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - get_process_delta_time())
		cam.h_offset = randf_range(-0.25, 0.25) * shake_t
		cam.v_offset = randf_range(-0.25, 0.25) * shake_t
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
