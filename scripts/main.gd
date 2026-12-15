extends Node3D
## The game: title screen -> the climb -> the summit.
## Couch co-op: P1 is Stiffles, P2 is Larry, split screen (left and right), each with their own camera.
## Solo: one player drives either pet (swap with Y / Tab) and the other one follows.

enum State { TITLE, PLAYING, WON }

var state := State.TITLE
var level: MountainLevel
var stiffles: Pet
var larry: Pet
var solo_cam: PetCamera        # solo (and the title): one camera, full screen
var cams: Array = []          # two players: one camera each, in the two halves
var split: Control
var snow: CPUParticles3D
var hud: CanvasLayer
var honey_label: Label
var hint_label: Label
var banner: Label
var title_box: Control
var p2_label: Label
var start_label: Label
var win_box: Control
var win_label: Label
var p2_joined := false
var starting_at := -1.0
var active: Pet                 # solo: the one you're driving


func _ready() -> void:
	Game.reset()
	_environment()
	level = MountainLevel.new().build()
	add_child(level)
	stiffles = _pet("stiffles", "p1_", Vector3(1.6, 0.6, 4.0))
	larry = _pet("larry", "p2_", Vector3(-1.6, 0.6, 4.0))
	stiffles.friend = larry
	larry.friend = stiffles
	level.campfires[0].light_up()
	_cameras()
	_snow()
	_hud()
	level.summit.reached.connect(_check_summit)
	Game.honey_changed.connect(func(c, t): honey_label.text = "Honey  %d / %d" % [c, t])
	Game.checkpoint_changed.connect(func(_p): _flash("Campfire! (checkpoint)"))
	level.shelf_plate.pressed.connect(func(): _flash("The lift is working!"))
	level.bridge_plate.pressed.connect(func(): _flash("A bridge slides out!"))
	level.ice.smashed.connect(func(): _flash("SMASH!"))
	honey_label.text = "Honey  0 / %d" % Game.honey_total
	_set_frozen(true)


func _pet(kind: String, prefix: String, at: Vector3) -> Pet:
	var p := Pet.new()
	p.setup(kind, prefix)
	p.position = at
	add_child(p)
	return p


## Skip the title (tests, and "play again").
func start(two_player: bool) -> void:
	Game.two_player = two_player
	state = State.PLAYING
	title_box.visible = false
	_set_frozen(false)
	split.visible = two_player
	solo_cam.active = not two_player
	solo_cam.snap()
	for c in cams:
		c.active = two_player
		c.snap()
	if two_player:
		stiffles.controlled = true; stiffles.prefix = "p1_"
		larry.controlled = true; larry.prefix = "p2_"
		hint_label.text = "Stiffles: A jump (twice!)   X head-butt          Larry: A jump   X fart-glide"
	else:
		_drive(stiffles)
		hint_label.text = "A jump   X head-butt / fart-glide   Y switch pet"
	_flash("Climb to the summit, together!")


func _drive(p: Pet) -> void:
	active = p
	for q in [stiffles, larry]:
		q.controlled = q == p
		q.prefix = "p1_"
	solo_cam.follow(p)
	_flash("Now playing: %s" % p.who.capitalize())


func _set_frozen(f: bool) -> void:
	stiffles.frozen = f
	larry.frozen = f


func _process(dt: float) -> void:
	match state:
		State.TITLE:
			_title(dt)
		State.PLAYING:
			if not Game.two_player and Input.is_action_just_pressed("p1_swap"):
				_drive(larry if active == stiffles else stiffles)
		State.WON:
			if Input.is_action_just_pressed("p1_jump") or Input.is_action_just_pressed("p1_start"):
				get_tree().reload_current_scene()
	if snow:
		var c: PetCamera = cams[0] if Game.two_player and state == State.PLAYING else solo_cam
		snow.global_position = c.global_position + Vector3(0, 12, 0)


func _title(_dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if Input.is_action_just_pressed("p2_jump") and not p2_joined:
		p2_joined = true
		p2_label.text = "P2  Larry  -  ready!"
		larry.play_sound("hello")
	if starting_at < 0.0 and (Input.is_action_just_pressed("p1_jump") or Input.is_action_just_pressed("p1_start")):
		starting_at = now
		stiffles.play_sound("hello")
	if starting_at >= 0.0:
		var left := 2.0 - (now - starting_at)
		start_label.text = "Starting...  (player 2 can still join)" if not p2_joined else "Starting!"
		if left <= 0.0 or p2_joined and left < 1.2:
			start(p2_joined)


func _check_summit() -> void:
	if state != State.PLAYING:
		return
	var needed: Array = [stiffles, larry] if Game.two_player else [active]
	for p in needed:
		if not level.summit.inside.has(p):
			return
	if not Game.two_player:                                     # solo: the other one catches up for the photo
		var other := larry if active == stiffles else stiffles
		other.global_position = active.global_position + Vector3(-1.6, 0.5, 0)
	win()


func win() -> void:
	state = State.WON
	Game.won = true
	stiffles.celebrate()
	larry.celebrate()
	stiffles.play_sound("laugh")
	win_label.text = "SUMMIT!\n\nHoney found: %d / %d\n\nPress A to climb again" % [Game.honey, Game.honey_total]
	win_box.visible = true


# ------------------------------------------------------------------ cameras

func _cameras() -> void:
	solo_cam = PetCamera.new().setup(stiffles, "p1_")
	add_child(solo_cam)
	solo_cam.cam.current = true
	solo_cam.snap()
	solo_cam.yaw = PI * 0.85                                     # the title: the two of them, from the front
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	split = HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 4)
	split.visible = false
	layer.add_child(split)
	for i in 2:
		var box := SubViewportContainer.new()
		box.stretch = true
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vp := SubViewport.new()                              # same world, its own camera
		vp.audio_listener_enable_3d = false
		box.add_child(vp)
		var pc := PetCamera.new().setup(stiffles if i == 0 else larry, "p%d_" % (i + 1))
		pc.active = false
		vp.add_child(pc)
		pc.cam.current = true
		split.add_child(box)
		cams.append(pc)
	for c in [solo_cam] + cams:
		c.arm.add_excluded_object(stiffles.get_rid())
		c.arm.add_excluded_object(larry.get_rid())


# ------------------------------------------------------------------ look

func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.2, 0.33, 0.6)
	mat.sky_horizon_color = Color(0.98, 0.72, 0.62)
	mat.ground_horizon_color = Color(0.85, 0.82, 0.9)
	mat.ground_bottom_color = Color(0.55, 0.6, 0.75)
	mat.sun_angle_max = 20.0
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.7, 0.84)
	env.fog_density = 0.003
	env.fog_sky_affect = 0.2
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, -40, 0)
	sun.light_color = Color(1.0, 0.88, 0.75)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)


func _snow() -> void:
	snow = CPUParticles3D.new()
	snow.amount = 500
	snow.lifetime = 6.0
	snow.preprocess = 6.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(30, 1, 14)
	snow.direction = Vector3(-0.3, -1, 0)
	snow.spread = 20
	snow.initial_velocity_min = 1.5
	snow.initial_velocity_max = 3.0
	snow.gravity = Vector3(-0.4, -0.6, 0)
	snow.scale_amount_min = 0.5
	snow.scale_amount_max = 1.2
	var m := SphereMesh.new(); m.radius = 0.05; m.height = 0.1; m.radial_segments = 4; m.rings = 2
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(1, 1, 1, 0.9)
	m.material = mat
	snow.mesh = m
	add_child(snow)


# ------------------------------------------------------------------ HUD

func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	l.add_theme_constant_override("outline_size", max(4, size / 6))
	return l


func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	honey_label = _label("", 30, Color(1.0, 0.8, 0.3))
	honey_label.position = Vector2(24, 18)
	hud.add_child(honey_label)
	hint_label = _label("", 20, Color(0.9, 0.95, 1.0))
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -44
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(hint_label)
	banner = _label("", 44, Color(1, 0.95, 0.7))
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.offset_top = 70
	banner.modulate.a = 0.0
	hud.add_child(banner)

	title_box = VBoxContainer.new()
	title_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(title_box as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	hud.add_child(title_box)
	for l in [_label("THE GRAND ADVENTURES OF", 34, Color(1, 0.88, 0.6)),
			_label("STIFFLES & LARRY", 84, Color(1.0, 0.78, 0.35)),
			_label("MOUNTAIN MAYHEM", 40, Color(0.95, 0.95, 1.0)),
			_label(" ", 24)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_box.add_child(l)
	var p1 := _label("P1  Stiffles  -  press A / Space to start", 28)
	p2_label = _label("P2  Larry  -  press A / Period to join", 28, Color(0.85, 0.85, 0.9))
	start_label = _label(" ", 26, Color(1, 0.9, 0.5))
	for l in [p1, p2_label, start_label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_box.add_child(l)

	win_box = CenterContainer.new()
	win_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_box.visible = false
	hud.add_child(win_box)
	win_label = _label("", 48, Color(1, 0.9, 0.5))
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_box.add_child(win_label)


func _flash(text: String) -> void:
	banner.text = text
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)
