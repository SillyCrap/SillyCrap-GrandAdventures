extends Node3D
class_name MineBee
## A Stinky Mine Bee: straw hat, goggles, a lamp, a pickaxe, a basket of jade on its back. It hovers about a
## patch of jadeite chipping at it for the honey inside (a lean in and a clink), mutters, and every so often lets
## rip: a green cloud, and anyone stood in it sniffs, gags and keels over.

const LINES := ["Smell that? That's productivity.", "*chip chip chip*", "Honey's in the rock, see. You just gotta want it.",
	"Don't light a match in here. Trust me.", "Oops. That one was me.", "*buzzzz... pfffft*", "Mine honey booze. Medicinal.",
	"Union rules: one fart break an hour. We take ours every minute."]
const REACH := 3.2                  # how far the smell carries

var home := Vector3.ZERO
var model: Node3D
var rig: Skeleton3D
var _joint := {}
var speech: Speech
var clock := 0.0
var phase := 0.0
var goal := Vector3.ZERO
var next_goal := 0.0
var next_chip := 0.0
var next_fart := 0.0
var next_line := 0.0
var farts := 0                      # (tests)
var chip_t := 0.0
var fart_sound: AudioStream
var voice: AudioStreamPlayer3D
var work_stops := 0
var loops_completed := 0
var _route := PackedVector3Array()
var _seams := PackedVector3Array()
var _leg := 0
var _holding := false
var _leave_at := 0.0
var _strikes := 0
var _ground_timer := 0.0
var _clearance_y := -INF
var _flight_y := 0.0
var _speed := 0.0
var _facing := 0.0
var _worker_rng := RandomNumberGenerator.new()


func build(at: Vector3, name_: String, seed_: int) -> MineBee:
	name = "MineBee_" + name_
	home = at
	position = at + Vector3(0, 1.6, 0)
	goal = position
	phase = seed_ * 1.7
	_worker_rng.seed = 84017 + seed_ * 2137
	_flight_y = position.y
	var path := "res://assets/models/props/mine_bee_rigged.glb"
	if not ResourceLoader.exists(path):
		path = "res://assets/models/props/mine_bee.glb"
	if ResourceLoader.exists(path):
		model = (load(path) as PackedScene).instantiate()
		model.scale = Vector3.ONE * 1.25
		Anime.toonify(model)
	else:
		model = MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.4; sm.height = 0.7
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.9, 0.7, 0.15); sm.material = m
		(model as MeshInstance3D).mesh = sm
	add_child(model)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		rig = skeletons[0] as Skeleton3D
		for i in rig.get_bone_count():
			_joint[rig.get_bone_name(i)] = i
	model.position.y = -0.6
	speech = Speech.new().setup(0.9, Folk.voice("queenbee"), 1.4)
	add_child(speech)
	voice = AudioStreamPlayer3D.new(); voice.unit_size = 4.0; voice.max_distance = 30.0
	add_child(voice)
	for p in ["res://assets/sounds/fart.wav", "res://assets/sounds/stiffles_fart.wav", "res://assets/sounds/larry_fart.wav"]:
		if ResourceLoader.exists(p):
			fart_sound = load(p)
			break
	next_fart = randf_range(4.0, 14.0)
	next_line = randf_range(3.0, 10.0)
	return self


## Authored world hover centers. A finite seam point gives a deliberate work stop
## at the corresponding index; INF marks turns in an aisle without fake chipping.
func set_work_route(centers: PackedVector3Array, seams: PackedVector3Array = PackedVector3Array()) -> MineBee:
	_route = centers.duplicate()
	_seams = seams.duplicate()
	_leg = 0
	_holding = false
	_strikes = 0
	_clearance_y = -INF
	return self


func _physics_process(dt: float) -> void:
	if _route.size() < 2:
		return
	_ground_timer -= dt
	if _ground_timer > 0.0:
		return
	_ground_timer = 0.28
	var p := global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.25, p - Vector3.UP * 3.45)
	q.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	# Following the mined floor is a small lift, not snapping onto ore piles,
	# rail cars, or across a portal. The authored Y remains the lower bound.
	_clearance_y = float(hit.position.y) + 1.28 if not hit.is_empty() and hit.normal.y > 0.55 else -INF


func _work_route(dt: float) -> void:
	goal = _route[_leg]
	var p := global_position
	var delta := goal - p
	var steer := Vector3(delta.x,0.0,delta.z)
	var look := steer
	if _holding:
		look = _seam_target() - p
		look.y = 0.0
		_speed = move_toward(_speed,0.0,dt*5.1)
		if clock >= _leave_at:
			_hold_finished()
		elif _strikes > 0 and clock >= next_chip:
			_strikes -= 1
			_chip()
			next_chip = clock + _worker_rng.randf_range(0.30,0.58)
	else:
		var distance := steer.length()
		if distance < 0.17 and absf(delta.y) < 1.13:
			var seam := _seam_target()
			if seam.is_finite():
				_holding = true
				_leave_at = clock + _worker_rng.randf_range(1.7,2.9)
				_strikes = 2 + _worker_rng.randi_range(0,1)
				next_chip = clock + 0.24
				work_stops += 1
				look = seam - p
				look.y = 0.0
			else:
				_hold_finished()
				var turn := _route[_leg] - p
				look = Vector3(turn.x,0.0,turn.z)
			_speed = 0.0
		else:
			var cruise := minf(2.05,sqrt(distance*5.2))
			_speed = move_toward(_speed,cruise,dt*3.3)
			if distance > 0.025:
				p += steer * (minf(distance,_speed*dt)/distance)
	var wanted_y := goal.y
	if is_finite(_clearance_y):
		wanted_y = clampf(_clearance_y,goal.y,goal.y+0.70)
	_flight_y = move_toward(_flight_y,wanted_y,dt*2.15)
	p.y = _flight_y + sin(clock*5.4 + phase)*0.093 + cos(clock*2.1 + phase)*0.033
	global_position = p
	if look.length_squared() > 0.018:
		_facing = lerp_angle(_facing,atan2(look.x,look.z),minf(1.0,dt*5.2))
		global_rotation.y = _facing


func _seam_target() -> Vector3:
	if _leg < _seams.size():
		return _seams[_leg]
	if _leg % 2:
		return Vector3.INF
	var before := _route[posmod(_leg-1,_route.size())]
	var after := _route[(_leg+1)%_route.size()]
	var outside := _route[_leg] - before.lerp(after,0.5)
	outside.y = 0.0
	return _route[_leg] + outside.normalized()*1.6


func _hold_finished() -> void:
	_holding = false
	_leg = (_leg+1)%_route.size()
	if _leg == 0:
		loops_completed += 1


func _chip() -> void:
	chip_t = 0.35
	var speaker = get_node_or_null("/root/Sfx")
	if speaker:
		speaker.play("punch",global_position,-22.0,randf_range(1.8,2.2),0.0)


func _local_wander(dt: float) -> void:
	if clock > next_goal:
		next_goal = clock + randf_range(3.0, 7.0)
		var a := randf() * TAU
		goal = home + Vector3(cos(a) * randf_range(1.5, 4.0), randf_range(1.0, 2.6), sin(a) * randf_range(1.5, 4.0))
	var to := goal - position
	position += to.limit_length(1.2*dt) + Vector3(0,sin(clock*6.0 + phase)*0.25*dt,0)
	var look := Vector3(home.x-position.x,0,home.z-position.z)
	if look.length() > 0.1:
		rotation.y = lerp_angle(rotation.y,atan2(look.x,look.z),minf(1.0,dt*3.0))
	if clock > next_chip:
		next_chip = clock + randf_range(1.2,3.0)
		_chip()


func _process(dt: float) -> void:
	clock += dt
	speech.clock = clock
	if _route.size() >= 2:
		_work_route(dt)
	else:
		_local_wander(dt)
	chip_t = maxf(0.0, chip_t - dt)
	model.rotation.x = sin(chip_t / 0.35 * PI) * (0.18 if rig else 0.45) + sin(clock * 9.0 + phase) * 0.04 + _speed*0.052
	model.rotation.z = sin(clock * 2.0 + phase) * 0.08
	if rig:
		_animate_rig()
	if clock > next_line:
		next_line = clock + randf_range(9.0, 18.0)
		speech.say(LINES[randi() % LINES.size()])
	if clock > next_fart:
		next_fart = clock + randf_range(10.0, 22.0)
		fart()


# The original model had fused wings/held tools and only leaned as one
# object. Each motion below now rotates an anatomically weighted joint;
# worker route, collision floor clearance and strike timing stay unchanged.
func _pose_joint(bone: String, euler: Vector3) -> void:
	var i: int = _joint.get(bone,-1)
	if i >= 0:
		rig.set_bone_pose_rotation(i,Quaternion.from_euler(euler))

func _animate_rig() -> void:
	var beat := sin(clock * TAU * 8.7 + phase)
	var flex := sin(clock * TAU * 8.7 + phase - .70)
	var strike := sin(chip_t / .35 * PI)
	_pose_joint("Wing_L",Vector3(0,-.14*beat,.33*beat))
	_pose_joint("Wing_R",Vector3(0,.14*beat,-.33*beat))
	_pose_joint("WingTip_L",Vector3(0,0,.10*flex))
	_pose_joint("WingTip_R",Vector3(0,0,-.10*flex))
	# Pickaxe stays on the same wrist throughout the chipping swing.
	_pose_joint("PickShoulder",Vector3(.48*strike,0,.07*strike))
	_pose_joint("PickElbow",Vector3(-.07*strike,0,0))
	_pose_joint("PickHand",Vector3(.10*strike,0,0))
	_pose_joint("Head",Vector3(.035*sin(clock*2.2+phase)+.04*strike,0,0))
	_pose_joint("Jaw",Vector3(.05*strike,0,0))
	var tremble := sin(clock*3.8+phase)
	_pose_joint("AntennaTip_L",Vector3(.055*tremble,0,0))
	_pose_joint("AntennaTip_R",Vector3(-.05*tremble,0,0))
	_pose_joint("LanternElbow",Vector3(.035*tremble,0,0))
	_pose_joint("FrontElbow",Vector3(-.025*tremble,0,0))
	_pose_joint("JadeElbow",Vector3(.026*tremble,0,0))
	_pose_joint("Knee_L",Vector3(.06*tremble,0,0))
	_pose_joint("Knee_R",Vector3(-.06*tremble,0,0))
	_pose_joint("Foot_L",Vector3(.07*tremble,0,0))
	_pose_joint("Foot_R",Vector3(-.07*tremble,0,0))


## Let rip: a green cloud; anyone close enough sniffs, gags and keels over.
func fart() -> void:
	farts += 1
	if fart_sound:
		voice.stream = fart_sound
		voice.pitch_scale = randf_range(0.6, 0.9)
		voice.play()
	var p := CPUParticles3D.new()
	p.one_shot = true; p.emitting = true; p.amount = 26; p.lifetime = 2.6; p.explosiveness = 0.85
	var q := SphereMesh.new(); q.radius = 0.35; q.height = 0.6; q.radial_segments = 8; q.rings = 4
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.55, 0.85, 0.25, 0.35); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m; p.mesh = q
	p.direction = Vector3(0, -0.3, 0); p.spread = 90.0; p.initial_velocity_min = 0.4; p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.15, 0); p.scale_amount_min = 0.8; p.scale_amount_max = 2.2
	p.position = position + Vector3(0, -0.4, 0)
	get_parent().add_child(p)
	get_tree().create_timer(3.0, false).timeout.connect(p.queue_free)
	var mn = get_tree().root.get_node_or_null("Main")
	if mn and mn.has_method("all_pets"):
		for pet in mn.all_pets():
			if is_instance_valid(pet) and pet.global_position.distance_to(global_position) < REACH and pet.has_method("_whiff"):
				pet._whiff(global_position)
