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


func build(at: Vector3, name_: String, seed_: int) -> MineBee:
	name = "MineBee_" + name_
	home = at
	position = at + Vector3(0, 1.6, 0)
	goal = position
	phase = seed_ * 1.7
	var path := "res://assets/models/props/mine_bee.glb"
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
	model.position.y = -0.6
	speech = Speech.new().setup(0.9, null, 1.4)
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


func _process(dt: float) -> void:
	clock += dt
	speech.clock = clock
	if clock > next_goal:                                                # pick a new spot by the rock to work at
		next_goal = clock + randf_range(3.0, 7.0)
		var a := randf() * TAU
		goal = home + Vector3(cos(a) * randf_range(1.5, 4.0), randf_range(1.0, 2.6), sin(a) * randf_range(1.5, 4.0))
	var to := goal - position
	var step := to.limit_length(1.2 * dt)
	position += step + Vector3(0, sin(clock * 6.0 + phase) * 0.25 * dt, 0)   # (bobbing on its wings)
	var look := Vector3(home.x - position.x, 0, home.z - position.z)
	if look.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), minf(1.0, dt * 3.0))
	if clock > next_chip:                                                # lean in, clink
		next_chip = clock + randf_range(1.2, 3.0)
		chip_t = 0.35
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play("punch", global_position, -22.0, randf_range(1.8, 2.2), 0.0)
	chip_t = maxf(0.0, chip_t - dt)
	model.rotation.x = sin(chip_t / 0.35 * PI) * 0.45 + sin(clock * 9.0 + phase) * 0.04
	model.rotation.z = sin(clock * 2.0 + phase) * 0.08
	if clock > next_line:
		next_line = clock + randf_range(9.0, 18.0)
		speech.say(LINES[randi() % LINES.size()])
	if clock > next_fart:
		next_fart = clock + randf_range(10.0, 22.0)
		fart()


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
