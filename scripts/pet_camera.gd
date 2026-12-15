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


func _snowfall() -> void:
	flakes = _flakes(260, Vector3(14, 1, 14), 0.07, 2.0)
	haze = _flakes(500, Vector3(34, 1, 34), 0.035, 3.0)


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


func _gusts(dt: float) -> void:
	gust_t += dt
	var w := sin(gust_t * 0.35) * 0.5 + sin(gust_t * 1.1) * 0.3
	var gust := maxf(0.0, sin(gust_t * 0.13) - 0.6) * 6.0              # now and then, a real gust
	var push := Vector3(w + gust, -0.4, w * 0.4 + gust * 0.3)
	if flakes:
		flakes.gravity = push
		haze.gravity = push * 1.2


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
