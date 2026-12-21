extends Control
## Isolated title theater: these decorative actors never enter the live game.
## The host owns save policy, game starts, settings, and controller assignments.
const STIFFLES := preload("res://assets/models/stiffles.glb")
const LARRY := preload("res://assets/models/larry.glb")
const HONEY := preload("res://assets/models/props/honey_jar.glb")
const WORDMARK := preload("res://scripts/title_beveled_wordmark.gd")
const AMBER := Color("#ffd07e")
const IVORY := Color("#f8ead2")
const PALE := Color("#b8cee0")
const BEATS := [
	[&"playbow",&"sniff"],[&"happy",&"laugh"],[&"hop",&"startled"],
	[&"laugh",&"playbow"],[&"happy",&"hop"],[&"dance",&"dance"],
	[&"playbow",&"laugh"],[&"idle",&"sniff"],
]
const TIMES := [0.,1.18,2.28,3.22,4.29,5.42,7.02,8.12]
const LOOP_TIME := 9.65
const INTRO_SECONDS := 2.18
const LETTER_Z := 1.16
const LAUNCH_Z := 2.11
const LETTER_Y := .94
const STIFFLES_HOME := 1.88
const LARRY_HOME := 4.58
var play_button: Button
var load_button: Button
var settings_button: Button
var seats: Label
var _menu: VBoxContainer
var _focus_order: Array[Button] = []
var _camera: Camera3D
var _stage: SubViewport
var _theater: SubViewportContainer
var _veil: ColorRect
var _clock := 0.0
var _beat := -1
var _stiffles: Node3D
var _larry: Node3D
var _jar: Node3D
var _pennant: MeshInstance3D
var _motes: Array[MeshInstance3D] = []
var _new_cb: Callable
var _load_cb: Callable
var _settings_cb: Callable
var _input_enabled := true
var _save_available := false
var _viewport_shown := false
var _intro_elapsed := 0.0
var _intro_done := false
var _jump_cues := PackedByteArray([0,0])
var _move_from := Vector3.ZERO
var _look_from := Vector3.ZERO
var _move_to := Vector3.ZERO
var _look_to := Vector3.ZERO
var _end_fov := 42.0
var _shot_clock := 0.0
var _portrait_stage := false
var _carrier_track := Vector3.ZERO
var _observed_ground: MeshInstance3D
var _peak_ground: ShaderMaterial
var _powder_puffs: Array[CPUParticles3D] = []
var _ground_flurry: CPUParticles3D
var _theme: AudioStreamPlayer

func _ready() -> void:
	name = "CliffsideTitle"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_create_theater()
	_create_menu()
	_create_theme()
	resized.connect(_layout)
	visibility_changed.connect(_update_rendering)
	_layout()
	_update_rendering()
	refresh_menu(_save_available, PackedInt32Array())
	_menu.hide()

func _create_theme() -> void:
	var song := load("res://assets/music/beyond_the_ridgeline.ogg") as AudioStreamOggVorbis
	if song == null:
		return
	_theme = AudioStreamPlayer.new()
	_theme.name = "RidgelineTitleTheme"
	_theme.process_mode = Node.PROCESS_MODE_ALWAYS
	_theme.bus = &"Music"
	_theme.volume_db = -11.0
	var loop := song.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	_theme.stream = loop
	add_child(_theme)


func _start_theme() -> void:
	if is_instance_valid(_theme) and is_visible_in_tree() and not _theme.playing:
		_theme.play()


func configure(new_cb: Callable, load_cb: Callable, settings_cb: Callable) -> void:
	_new_cb = new_cb
	_load_cb = load_cb
	_settings_cb = settings_cb

func refresh_menu(has_save: bool, slots: PackedInt32Array) -> void:
	_save_available = has_save
	if not is_instance_valid(load_button):
		return
	var previous := get_viewport().gui_get_focus_owner()
	load_button.disabled = not has_save
	if _menu.visible and previous == load_button and load_button.disabled:
		play_button.grab_focus()
	var joined := PackedStringArray()
	for slot: int in range(1, 6):
		joined.append("P%d %s" % [slot, "✓" if slots.has(slot) else "○"])
	seats.text = "  ·  ".join(joined)

func set_menu_active(active: bool) -> void:
	_input_enabled = active
	_menu.visible = active and _intro_done
	if _menu.visible and is_visible_in_tree():
		play_button.grab_focus()

func activate_focused() -> void:
	if not _input_enabled or not _intro_done or not is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if not _focus_order.has(focused) or focused.disabled:
		focused = play_button
	focused.pressed.emit()

func navigate(step: int) -> void:
	if not _input_enabled or not _intro_done or not is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	var pos := _focus_order.find(focused)
	if pos < 0:
		play_button.grab_focus()
		return
	for i in _focus_order.size():
		pos = posmod(pos + step, _focus_order.size())
		if not _focus_order[pos].disabled:
			_focus_order[pos].grab_focus()
			return

## True only for the single input which completes an in-progress intro.
## The host consumes it before activating New, Load, or Settings.
func skip_intro() -> bool:
	if _intro_done or not is_visible_in_tree():
		return false
	_end_intro()
	return true

func _end_intro() -> void:
	_intro_done = true
	_intro_elapsed = INTRO_SECONDS
	_stiffles.position = Vector3(STIFFLES_HOME, LETTER_Y, LETTER_Z)
	_larry.position = Vector3(LARRY_HOME, LETTER_Y, LETTER_Z)
	_beat = -1
	_clock = 0.0
	_frame_camera(1.0)
	set_menu_active(_input_enabled)
	if _menu.visible:
		_menu.modulate.a = 0.0
		create_tween().tween_property(_menu,"modulate:a",1.0,.18)

func _create_menu() -> void:
	_veil = ColorRect.new()
	_veil.mouse_filter = MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := Shader.new()
	shade.code = """
shader_type canvas_item;
uniform bool portrait = false;
void fragment() {
	float fade = portrait ? smoothstep(.25, .95, UV.y) : pow(1.0 - UV.x, 2.55);
	float edges = smoothstep(.47, .79, length((UV-.5)*vec2(1.0,.8)))*.28;
	COLOR = vec4(.026,.058,.105, clamp(fade*.91+edges,0.0,.96));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shade
	_veil.material = mat
	add_child(_veil)
	_menu = VBoxContainer.new()
	_menu.name = "TitleOptions"
	_menu.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_theme_constant_override("separation", 9)
	add_child(_menu)
	var tag := _text("THE GRAND ADVENTURES OF", 19, PALE)
	_menu.add_child(tag)
	var heading := _text("STIFFLES & LARRY", 44, AMBER)
	heading.name = "TitleWordmark"
	_menu.add_child(heading)
	var tagline := _text("Two friends. One very bad idea.", 19, IVORY)
	_menu.add_child(tagline)
	var divider := ColorRect.new()
	divider.color = Color(AMBER, .56)
	divider.custom_minimum_size.y = 2
	divider.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_child(divider)
	play_button = _button("New Game", func(): if _new_cb.is_valid(): _new_cb.call())
	play_button.name = "NewGame"
	load_button = _button("Load Game", func(): if _load_cb.is_valid(): _load_cb.call())
	load_button.name = "LoadGame"
	settings_button = _button("Settings", func(): if _settings_cb.is_valid(): _settings_cb.call())
	settings_button.name = "Settings"
	_menu.add_child(_text("LOCAL PARTY  /  UP TO 5 PLAYERS", 14, AMBER))
	seats = _text("", 17, IVORY)
	seats.name = "JoinedSeats"
	_menu.add_child(seats)
	_menu.add_child(_text("A to join · P1 chooses the adventure", 14, PALE))
	_menu.add_child(_text("↑ ↓  Select   ·   Enter  Confirm", 13, PALE))
	for i in _focus_order.size():
		var b := _focus_order[i]
		b.focus_neighbor_top = b.get_path_to(_focus_order[posmod(i-1,_focus_order.size())])
		b.focus_neighbor_bottom = b.get_path_to(_focus_order[posmod(i+1,_focus_order.size())])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)

func _text(s: String, px: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", Color("#101f35"))
	l.add_theme_constant_override("outline_size", 3)
	if px >= 44:
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["DejaVu Sans", "Arial", "Noto Sans"])
		font.font_weight = 900
		l.add_theme_font_override("font", font)
	return l

func _button(s: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", _skin(Color("#17263d"), Color("#507183")))
	b.add_theme_stylebox_override("hover", _skin(Color("#294458"), AMBER))
	b.add_theme_stylebox_override("focus", _skin(Color("#294458"), AMBER, 3))
	b.add_theme_stylebox_override("pressed", _skin(Color("#6c482d"), AMBER, 3))
	b.add_theme_stylebox_override("disabled", _skin(Color("#152439"), Color("#354959")))
	b.add_theme_color_override("font_color", IVORY)
	b.add_theme_color_override("font_focus_color", AMBER)
	b.add_theme_color_override("font_disabled_color", Color("#7b91a8"))
	b.pressed.connect(cb)
	_menu.add_child(b)
	_focus_order.append(b)
	return b

func _skin(fill: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var m := StyleBoxFlat.new()
	m.bg_color = fill
	m.border_color = edge
	m.set_border_width_all(width)
	m.set_corner_radius_all(11)
	m.content_margin_left = 19
	m.content_margin_right = 14
	return m

func _layout() -> void:
	if not is_instance_valid(_camera) or size.x < 20.0 or size.y < 20.0:
		return
	var portrait := size.x / size.y < 1.13
	_portrait_stage = portrait
	(_veil.material as ShaderMaterial).set_shader_parameter("portrait", portrait)
	var heading: Label = _menu.get_node("TitleWordmark")
	var width := minf(510.0, size.x*.40) if not portrait else minf(size.x*.91, 510.0)
	var scale_ui := clampf(minf(size.y / (760.0 if portrait else 480.0), width/490.),.5,1.0)
	heading.add_theme_font_size_override("font_size", 44)
	_menu.scale = Vector2.ONE * scale_ui
	_menu.custom_minimum_size.x = 480.
	_menu.size.x = 480.
	var height := _menu.get_combined_minimum_size().y*scale_ui
	_menu.position = Vector2((size.x-480.*scale_ui)*.5,maxf(12.,size.y-height-28.)) if portrait else Vector2(size.x*.052,maxf(12.,(size.y-height)*.51))
	_theater.stretch_shrink = maxi(1, ceili(maxf(size.x/1360.,size.y/900.)))
	_end_fov = 45.0 if portrait else 41.0
	var portrait_back := clampf(.625*17.15/maxf(.29,size.x/size.y),12.3,34.0)
	_move_to = Vector3(3.32,3.68,portrait_back) if portrait else Vector3(1.34,3.25,11.95)
	_look_to = Vector3(3.32,-.82,.13) if portrait else Vector3(1.32,1.80,-.07)
	_move_from = Vector3(2.52,2.84,portrait_back-1.25) if portrait else Vector3(-.72,2.08,10.34)
	_look_from = Vector3(3.18,-.48,.38) if portrait else Vector3(1.69,1.58,.40)
	_frame_camera(1.0 if _intro_done else clampf(_intro_elapsed/INTRO_SECONDS,0.,1.))

func _frame_camera(t: float) -> void:
	# Ease into the same gentle orbit used after the options appear; there is
	# no locked reverse angle, cut, or camera stall at the reveal.
	var blend := t*t*(3.0-2.0*t)
	var wave := _shot_clock*.37
	var accent := .62 if _portrait_stage else 1.0
	var orbit := Vector3(.96*sin(wave)*accent,.18*sin(wave*.62),.35*(1.0-cos(wave)))
	_camera.position = _move_from.lerp(_move_to,blend)+orbit
	_camera.fov = lerpf(_end_fov+4.,_end_fov,blend)
	_camera.look_at(_look_from.lerp(_look_to,blend)+Vector3(
		.21*(1.0-blend)*sin(wave),0.,0.)+_carrier_track+Vector3(.30*orbit.x,0.,0.))
	_camera.rotate_object_local(Vector3.BACK,.022*(1.0-blend)+.010*sin(wave))

func _intro_step(dt: float) -> void:
	_intro_elapsed = minf(_intro_elapsed + dt, INTRO_SECONDS)
	# Stagger the two jumps so Larry is still rising while Stiffles lands.
	for i in 2:
		var actor := _stiffles if i==0 else _larry
		var x := STIFFLES_HOME if i==0 else LARRY_HOME
		var delay := .61 + i*.22
		var t := clampf((_intro_elapsed-delay)/.66,0.,1.)
		if t==0.0 and _jump_cues[i]==0:
			_play(actor,&"idle")
			_jump_cues[i]=1
		if t>0.0 and _jump_cues[i]<=1:
			_play(actor,&"hop")
			_jump_cues[i]=2
			_peak_ground.set_shader_parameter("hoof_disturbance_%d" % i,1.0)
			_powder_puffs[i].restart()
		if t>=1.0 and _jump_cues[i]==2:
			_play(actor,&"happy")
			_jump_cues[i]=3
		actor.position = Vector3(x + (.77 if i==1 else -.68)*(1.0-t),
			lerpf(.025,LETTER_Y,t) + sin(PI*t)*.76,lerpf(LAUNCH_Z,LETTER_Z,t))
		actor.rotation.y = lerpf(-.36 if i==1 else .38,-.20 if i==1 else .27,t)
	_follow_title_players(dt)
	_frame_camera(_intro_elapsed/INTRO_SECONDS)
	if _intro_elapsed>=INTRO_SECONDS:
		_end_intro()


func _update_rendering() -> void:
	if not is_instance_valid(_stage):
		return
	_viewport_shown = is_visible_in_tree()
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _viewport_shown else SubViewport.UPDATE_DISABLED
	_stage.process_mode = Node.PROCESS_MODE_INHERIT if _viewport_shown else Node.PROCESS_MODE_DISABLED
	set_process(_viewport_shown)
	if _viewport_shown and is_instance_valid(_theme) and not _theme.playing:
		# Start from the first processed title frame, not while Main is
		# still constructing the level behind the initial cover.
		if not get_tree().process_frame.is_connected(_start_theme):
			get_tree().process_frame.connect(_start_theme, CONNECT_ONE_SHOT)
	elif not _viewport_shown and is_instance_valid(_theme):
		_theme.stop()
	if not _viewport_shown:
		for actor in [_stiffles, _larry]:
			var anim := _anim(actor)
			if anim:
				anim.pause()

func _create_theater() -> void:
	_theater = SubViewportContainer.new()
	_theater.name = "PeakTheater"
	_theater.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_theater.mouse_filter = MOUSE_FILTER_IGNORE
	_theater.stretch = true
	add_child(_theater)
	_stage = SubViewport.new()
	_stage.name = "PeakWorld"
	_stage.own_world_3d = true
	_stage.handle_input_locally = false
	_stage.gui_disable_input = true
	_stage.msaa_3d = Viewport.MSAA_2X if not OS.has_feature("android") else Viewport.MSAA_DISABLED
	_theater.add_child(_stage)
	var world := Node3D.new()
	_stage.add_child(world)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b5cced")
	env.ambient_light_energy = 0.58
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.sky_material = _sky_material()
	env.sky = sky
	env_node.environment = env
	world.add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.,-35.,0.)
	sun.light_color = Color("#ffdfb0")
	sun.light_energy = 1.35
	# The small coat details on the imported rigs remain readable on handheld.
	sun.shadow_enabled = not OS.has_feature("android")
	sun.directional_shadow_max_distance = 25.
	world.add_child(sun)
	_camera = Camera3D.new()
	_camera.name = "PeakCamera"
	world.add_child(_camera)
	_camera.current = true
	_cliff(world)
	_peak_marker(world)
	_title_sculpture(world)
	_peak_grass(world)
	_summit_snow(world)
	_stiffles = _actor(world, STIFFLES, Vector3(STIFFLES_HOME-.68,.025,LAUNCH_Z), .38, 1.61)
	_larry = _actor(world, LARRY, Vector3(LARRY_HOME+.77,.025,LAUNCH_Z), -.36, 2.06)
	_jar = _actor(world, HONEY, Vector3(3.28,.055,1.77), .32, .47)
	for actor: Node3D in [_stiffles,_larry]:
		var anim := _anim(actor)
		if anim and anim.has_animation(&"idle"):
			var idle := anim.get_animation(&"idle").duplicate() as Animation
			idle.loop_mode = Animation.LOOP_LINEAR
			var base_lib := anim.get_animation_library(&"").duplicate() as AnimationLibrary
			base_lib.remove_animation(&"idle")
			base_lib.add_animation(&"idle",idle)
			anim.remove_animation_library(&"")
			anim.add_animation_library(&"",base_lib)
	var mote_material := StandardMaterial3D.new()
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.albedo_color = Color("#ffd384")
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = .022
	mote_mesh.height = .044
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 3
	mote_mesh.material = mote_material
	for i in 9:
		var mote := MeshInstance3D.new()
		mote.mesh = mote_mesh
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mote)
		_motes.append(mote)

func _actor(parent: Node3D, art: PackedScene, at: Vector3, yaw: float, height: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	parent.add_child(holder)
	var model := art.instantiate() as Node3D
	holder.add_child(model)
	var bounds := AABB()
	for child in model.find_children("*","MeshInstance3D",true,false):
		var mesh := child as MeshInstance3D
		if not mesh.mesh:
			continue
		var t := holder.global_transform.affine_inverse()*mesh.global_transform
		var box: AABB = t * mesh.get_aabb()
		bounds = box if not bounds.has_volume() else bounds.merge(box)
	if bounds.size.y > .01:
		var factor := height / bounds.size.y
		model.scale *= factor
		model.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	return holder

func _anim(actor: Node3D) -> AnimationPlayer:
	return actor.find_child("AnimationPlayer",true,false) as AnimationPlayer if is_instance_valid(actor) else null

func _play(actor: Node3D, key: StringName) -> void:
	var anim := _anim(actor)
	if anim and anim.has_animation(key):
		anim.play(key,.16)

func _process(dt: float) -> void:
	if not _viewport_shown:
		return
	_shot_clock += dt
	_pennant.rotation.x = .07*sin((_clock+_intro_elapsed)*3.1)+.035*sin((_clock+_intro_elapsed)*6.9)
	if not _intro_done:
		_intro_step(dt)
		return
	_clock = fmod(_clock + dt, LOOP_TIME)
	var beat := 0
	for i in TIMES.size():
		if _clock >= TIMES[i]:
			beat = i
	if beat != _beat:
		_beat = beat
		_play(_stiffles,BEATS[beat][0])
		_play(_larry,BEATS[beat][1])
	# The two ledge-hops are intentionally small. Landings always return to
	# the same crown plane of the sandstone wordmark, never off the edge.
	var goat_hop := _cap_hop(2.28,.56)
	var llama_hop := _cap_hop(4.29,.59)
	var prance := smoothstep(5.52,5.85,_clock)*(1.0-smoothstep(6.82,7.15,_clock))
	var attention := smoothstep(.0,.53,_clock)*(1.0-smoothstep(1.9,2.26,_clock))
	var wiggle := sin((_clock-5.42)*11.0)*prance
	_stiffles.position = Vector3(STIFFLES_HOME + goat_hop*.078 + wiggle*.042,LETTER_Y+goat_hop*.39,LETTER_Z + .061*goat_hop + .030*wiggle)
	_larry.position = Vector3(LARRY_HOME - llama_hop*.096 - wiggle*.038,LETTER_Y+llama_hop*.33,LETTER_Z - .043*llama_hop - .03*wiggle)
	_stiffles.rotation.y = .18+.24*attention+.059*wiggle + .10*goat_hop
	_larry.rotation.y = -.15-.32*attention-.048*wiggle-.11*llama_hop
	_jar.rotation.z = sin(_clock*18.)*goat_hop*.14
	_jar.position.x = 3.28+.06*goat_hop
	_follow_title_players(dt)
	_frame_camera(1.0)
	for i in _motes.size():
		var p := fposmod(_clock*.31+float(i)/_motes.size(),1.)
		var s := sin(p*PI)
		_motes[i].scale = Vector3.ONE*s*(.52+float(i%3)*.27)
		_motes[i].position = Vector3(3.28+.49*sin(p*4.+i), .49+p*1.3,
				1.64+.32*cos(p*4.8+i))

func _cap_hop(begin: float, span: float) -> float:
	var t := clampf((_clock-begin)/span,0.0,1.0)
	return sin(t*PI)

func _follow_title_players(dt: float) -> void:
	var midpoint := (_stiffles.position+_larry.position)*.5
	var mark_center := Vector3((STIFFLES_HOME+LARRY_HOME)*.5,LETTER_Y,LETTER_Z)
	var offset := midpoint-mark_center
	var goal := Vector3(clampf(offset.x,-.38,.38)*.35,clampf(offset.y,-.7,.52)*.21,clampf(offset.z,-.75,.77)*.19)
	_carrier_track = _carrier_track.lerp(goal,1.0-exp(-2.25*dt))

func _title_sculpture(parent: Node3D) -> void:
	var words := MeshInstance3D.new()
	words.name = "SummitTitleLetters"
	var letters := WORDMARK.make()
	words.mesh = letters
	words.position = Vector3(3.30,.04,LETTER_Z)
	letters.surface_set_material(0,_sandstone_finish(Color("#a66031"),Color("#dfa75a")))
	letters.surface_set_material(1,_sandstone_finish(Color("#ac753e"),Color("#e6bc79")))
	letters.surface_set_material(2,_sandstone_finish(Color("#744629"),Color("#b27c49")))
	parent.add_child(words)
	# A partly snow-buried plinth keeps rounded and open glyphs grounded.
	var base := MeshInstance3D.new()
	var slate := BoxMesh.new()
	slate.size = Vector3(6.92,.115,1.00)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#554d4b")
	stone.roughness = .93
	slate.material = stone
	base.position = Vector3(3.30,.011,LETTER_Z)
	base.mesh = slate
	parent.add_child(base)

func _sandstone_finish(dark: Color, bright: Color) -> ShaderMaterial:
	var weathered := Shader.new()
	weathered.code = """
shader_type spatial;
uniform vec4 warm_low : source_color;
uniform vec4 warm_high : source_color;
uniform sampler2D quarry_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D quarry_relief : filter_linear_mipmap, repeat_enable;
varying vec3 stone_pos;
varying vec3 stone_normal;
float h(vec2 u) { return fract(sin(dot(u,vec2(83.51,176.42)))*43758.5453); }
float n(vec2 u) {
	vec2 b=floor(u), f=fract(u);
	f=f*f*(3.-2.*f);
	return mix(mix(h(b),h(b+vec2(1,0)),f.x),mix(h(b+vec2(0,1)),h(b+vec2(1,1)),f.x),f.y);
}
void vertex() { stone_pos=VERTEX; stone_normal=NORMAL; }
void fragment() {
	vec3 p=stone_pos;
	vec2 slab=vec2(p.x + p.z*.62,p.y+p.z*.21);
	float broad=n(slab*4.5);
	float medium=n(slab*24.0+vec2(17.3,2.8));
	float dust=n(slab*175.0);
	float tilt=slab.y+.057*n(vec2(slab.x*2.6,slab.y*4.1));
	float bands=.5+.5*sin(tilt*72.0+4.6*n(slab*3.8));
	float seams=smoothstep(.89,.99,sin(tilt*27.0+1.1*broad));
	float pores=smoothstep(.79,.94,n(slab*112.0))*smoothstep(.25,.65,medium);
	vec3 tri = pow(abs(normalize(stone_normal)),vec3(5.0));
	tri /= max(.001,tri.x+tri.y+tri.z);
	vec3 scan = texture(quarry_color,p.zy*1.39).rgb*tri.x+
		texture(quarry_color,p.xz*1.39).rgb*tri.y+
		texture(quarry_color,p.xy*1.39).rgb*tri.z;
	float scan_luma = dot(scan,vec3(.2126,.7152,.0722));
	float photo_height = texture(quarry_relief,p.zy*1.39).r*tri.x+
		texture(quarry_relief,p.xz*1.39).r*tri.y+
		texture(quarry_relief,p.xy*1.39).r*tri.z;
	float ochre=clamp(.15+.36*broad+.18*medium+.13*bands+.28*smoothstep(.1,.58,scan_luma),0.,1.);
	vec3 stone=mix(warm_low.rgb,warm_high.rgb,ochre);
	ALBEDO=stone*(.87+.10*dust+.10*bands-.12*seams-.23*pores+.17*photo_height);
	METALLIC=0.0;
	ROUGHNESS=.88+.10*dust;
	SPECULAR=.21;
	float relief = photo_height*.008 + dust*.00055 + medium*.0036 + bands*.0022 - pores*.0035 - seams*.002;
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	vec3 normal=normalize(NORMAL);
	vec3 tangent_x=cross(dy,normal);
	vec3 tangent_y=cross(normal,dx);
	float det=dot(dx,tangent_x);
	vec3 bump=dFdx(relief)*tangent_x+dFdy(relief)*tangent_y;
	NORMAL=normalize(max(abs(det),.000001)*normal-sign(det)*bump);
}
"""
	var material := ShaderMaterial.new()
	material.shader = weathered
	material.set_shader_parameter("warm_low",dark)
	material.set_shader_parameter("warm_high",bright)
	material.set_shader_parameter("quarry_color",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	material.set_shader_parameter("quarry_relief",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	return material

func _peak_grass(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 54051
	var art := SurfaceTool.new()
	art.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var yaw := rng.randf_range(0.,TAU)
		var forward := Vector3(cos(yaw),0.,sin(yaw))
		var right := Vector3(-forward.z,0.,forward.x)
		var blade := rng.randf_range(.15,.49)
		var base := forward*rng.randf_range(.015,.16)
		var middle := base+Vector3.UP*blade*.54+forward*blade*.22
		var tip := base+Vector3.UP*blade+forward*blade*.53
		var w := rng.randf_range(.012,.024)
		var color := Color("#587453").lerp(Color("#99865c"),rng.randf())
		_face(art,base-right*w,middle-right*w*.63,base+right*w,color.darkened(.20))
		_face(art,base+right*w,middle-right*w*.63,middle+right*w*.63,color)
		_face(art,middle-right*w*.63,tip,middle+right*w*.63,color.lightened(.16))
	art.generate_normals()
	var grass_mesh := art.commit()
	var grass_shader := Shader.new()
	grass_shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying float blade_height;
void vertex() {
	blade_height = VERTEX.y;
	vec3 at = MODEL_MATRIX[3].xyz;
	float gust= .60+.59*sin(TIME*1.69-at.x*.64+at.z*.67);
	float wave = sin(TIME*2.6+at.x*1.43+at.z*.87)*gust+.28*sin(TIME*6.0+at.x*2.73);
	VERTEX.x += (.43+wave)*VERTEX.y*VERTEX.y*1.22;
	VERTEX.z += wave*VERTEX.y*VERTEX.y*.61;
}
void fragment() {
	vec3 meadow = COLOR.rgb * (.77 + blade_height*.35);
	float frost=smoothstep(.27,.47,blade_height)*(.55+.27*sin(blade_height*63.));
	ALBEDO = mix(meadow,vec3(.72,.81,.88),frost);
	ROUGHNESS = .96;
	BACKLIGHT = vec3(.09,.075,.031);
}
"""
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = grass_shader
	grass_mesh.surface_set_material(0,grass_mat)
	var stamps := MultiMesh.new()
	stamps.transform_format = MultiMesh.TRANSFORM_3D
	stamps.mesh = grass_mesh
	stamps.instance_count = 544
	for i in 544:
		var theta := TAU*float(i%176)/176.+rng.randf_range(-.047,.047)
		var radius := rng.randf_range(.72,.925) if i<176 else rng.randf_range(.55,.86)
		var at := Vector3(3.16+cos(theta)*4.48*radius,.008,sin(theta)*2.98*radius)
		if i>=352:
			var outer := rng.randf_range(1.01,2.65)
			at = Vector3(3.16+cos(theta)*4.54*outer,0.,sin(theta)*3.22*outer)
		at.y = _hill_height(at.x,at.z)+.035
		var f := rng.randf_range(.44,1.28)
		if at.z>1.64 and at.x>-.06 and at.x<6.67:
			f *= .48 if at.z<3.2 else .9
		var basis := Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3.ONE*f)
		stamps.set_instance_transform(i,Transform3D(basis,at))
	var batch := MultiMeshInstance3D.new()
	batch.name = "WindCombedGrass"
	batch.multimesh = stamps
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)

func _summit_snow(parent: Node3D) -> void:
	# A small soft billboard shared by both push-off wisps and wind on the ground.
	# No world snow state, heightfield, collision, or snow simulation.
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("#f3f6fd"),Color(1.,1.,1.,0.)])
	fade.offsets = PackedFloat32Array([0.,1.])
	var soft := GradientTexture2D.new()
	soft.gradient = fade
	soft.width = 28
	soft.height = 28
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(.5,.5)
	soft.fill_to = Vector2(.5,0.)
	var snow := StandardMaterial3D.new()
	snow.albedo_texture = soft
	snow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	snow.vertex_color_use_as_albedo = true
	snow.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(.36,.25)
	quad.material = snow
	var age := Gradient.new()
	age.colors = PackedColorArray([Color(1.,1.,1.,0.),Color(1.,1.,1.,.55),Color(1.,1.,1.,.23),Color(1.,1.,1.,0.)])
	age.offsets = PackedFloat32Array([0.,.12,.53,1.])
	for i in 2:
		var puff := CPUParticles3D.new()
		puff.name = "StifflesPushOffPowder" if i==0 else "LarryPushOffPowder"
		puff.emitting = false
		puff.one_shot = true
		puff.amount = 22
		puff.lifetime = .73
		puff.explosiveness = .93
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		puff.emission_box_extents = Vector3(.27,.025,.29)
		puff.direction = Vector3(1.,.59,.14)
		puff.spread = 32.
		puff.gravity = Vector3(.6,-.84,0.)
		puff.initial_velocity_min = .70
		puff.initial_velocity_max = 1.46
		puff.scale_amount_min = .42
		puff.scale_amount_max = 1.28
		puff.color_ramp = age
		puff.mesh = quad
		puff.position = Vector3(1.20 if i==0 else 5.35,.11,LAUNCH_Z)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(puff)
		_powder_puffs.append(puff)
	var wind_age := Gradient.new()
	wind_age.colors = PackedColorArray([Color(1.,1.,1.,0.),Color(1.,1.,1.,.17),Color(1.,1.,1.,.12),Color(1.,1.,1.,0.)])
	wind_age.offsets = PackedFloat32Array([0.,.16,.54,1.])
	_ground_flurry = CPUParticles3D.new()
	_ground_flurry.name = "WindScudAtSnowLevel"
	_ground_flurry.emitting = true
	_ground_flurry.amount = 28
	_ground_flurry.preprocess = 1.10
	_ground_flurry.lifetime = 2.78
	_ground_flurry.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ground_flurry.emission_box_extents = Vector3(.33,.026,.82)
	_ground_flurry.direction = Vector3(1.,.008,.10)
	_ground_flurry.spread = 4.0
	_ground_flurry.gravity = Vector3(.05,0.,0.)
	_ground_flurry.initial_velocity_min = 1.34
	_ground_flurry.initial_velocity_max = 2.1
	_ground_flurry.scale_amount_min = .48
	_ground_flurry.scale_amount_max = 1.16
	_ground_flurry.color_ramp = wind_age
	_ground_flurry.mesh = quad
	_ground_flurry.position = Vector3(.39,.09,1.16)
	_ground_flurry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(_ground_flurry)

func _hill_height(x: float, z: float) -> float:
	var dx := x-3.25
	var radial := Vector2(dx/7.3,(z+.45)/4.8).length()
	var slope := maxf(0.,radial-.82)
	var contour := .57*sin(dx*.34-z*.27)*cos(z*.27)+.45*sin(dx*.21+z*.49)+.54*cos(dx*.32+z*.16)
	return -2.11*pow(slope,1.33)+contour*smoothstep(0.0,1.27,slope)

func _cliff(parent: Node3D) -> void:
	# One broad continuous massif, not an overhanging island. It fills the
	# foreground out to the camera and falls away below the distant ranges.
	const SIDE_X := 67
	const SIDE_Z := 65
	const STEP := 1.25
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(SIDE_X*SIDE_Z)
	normals.resize(vertices.size())
	colors.resize(vertices.size())
	var snow := Color("#e0d9d3")
	var granite := Color("#7e7b87")
	for j in SIDE_Z:
		for i in SIDE_X:
			var x := 3.22 + (i-33)*STEP
			var z := (j-32)*STEP
			var y := _hill_height(x,z)
			var dx := (_hill_height(x+.17,z)-_hill_height(x-.17,z))/.34
			var dz := (_hill_height(x,z+.17)-_hill_height(x,z-.17))/.34
			var k := j*SIDE_X+i
			vertices[k] = Vector3(x,y,z)
			normals[k] = Vector3(-dx,1.,-dz).normalized()
			colors[k] = snow.lerp(granite,.37*smoothstep(.18,1.15,Vector2(dx,dz).length()))
			if i+1<SIDE_X and j+1<SIDE_Z:
				indices.append_array(PackedInt32Array([k,k+1,k+SIDE_X+1,k,k+SIDE_X+1,k+SIDE_X]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertices
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=indices
	var hill := ArrayMesh.new()
	hill.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var ground := MeshInstance3D.new()
	ground.name = "ContinuousTitleHill"
	ground.mesh = hill
	_peak_ground = _cliff_material()
	ground.material_override = _peak_ground
	parent.add_child(ground)
	_observed_ground = ground
	var rng := RandomNumberGenerator.new()
	rng.seed = 4511
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#737c87")
	rock_mat.roughness = .92
	var rock_mesh := SphereMesh.new()
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	var scatter := MultiMesh.new()
	scatter.transform_format = MultiMesh.TRANSFORM_3D
	scatter.use_colors = true
	scatter.mesh = rock_mesh
	scatter.instance_count = 27
	for i in 27:
		var theta := TAU*float(i)/27.+rng.randf_range(-.23,.25)
		var r := rng.randf_range(1.05,2.16)
		var x := 3.18 + cos(theta)*5.9*r
		var z := sin(theta)*3.7*r
		var size := Vector3(.73,.45,.52)*rng.randf_range(.47,2.1)
		var up := Basis.from_euler(Vector3(.12,theta,.13)).scaled(size)
		scatter.set_instance_transform(i,Transform3D(up,Vector3(x,_hill_height(x,z)-size.y*.15,z)))
		scatter.set_instance_color(i,Color.WHITE.lerp(Color("#9aa0b4"),rng.randf()))
	var stones := MultiMeshInstance3D.new()
	stones.name = "EmbeddedSummitScree"
	stones.multimesh = scatter
	stones.material_override = rock_mat
	parent.add_child(stones)

func _face(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, shade: Color) -> void:
	s.set_color(shade)
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)

func _cliff_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 local_p;
varying vec3 hill_n;
uniform float hoof_disturbance_0=0.;
uniform float hoof_disturbance_1=0.;
float hash(vec2 p) { return fract(sin(dot(p,vec2(120.0,317.0)))*43758.5); }
float grit(vec2 p) {
	vec2 c = floor(p), t = fract(p); t = t*t*(3.0-2.0*t);
	return mix(mix(hash(c),hash(c+vec2(1,0)),t.x),mix(hash(c+vec2(0,1)),hash(c+vec2(1,1)),t.x),t.y);
}
float cloven(vec2 p, vec2 center, float yaw) {
	vec2 d=p-center;
	d=vec2(d.x*cos(yaw)+d.y*sin(yaw),-d.x*sin(yaw)+d.y*cos(yaw));
	float left=length(vec2((d.x-.028)/.026,(d.y+.002)/.083));
	float right=length(vec2((d.x+.028)/.025,(d.y-.002)/.078));
	return 1.-smoothstep(.66,1.15,min(left,right));
}
float tracks(vec2 p,vec2 at,float yaw) {
	vec2 along=vec2(sin(yaw),cos(yaw)), across=vec2(cos(yaw),-sin(yaw));
	return max(max(cloven(p,at+along*.30+across*.20,yaw),cloven(p,at+along*.30-across*.20,yaw)),
		max(cloven(p,at-along*.28+across*.20,yaw),cloven(p,at-along*.28-across*.20,yaw)));
}
void vertex(){ local_p=VERTEX; hill_n=NORMAL; }
void fragment() {
	vec3 base = pow(max(COLOR.rgb,vec3(.002)),vec3(2.1));
	float shelf = smoothstep(-.42,-.015,local_p.y);
	float ledge = smoothstep(.70,.966,normalize(hill_n).y);
	float weather = grit(local_p.xz*.49);
	float snow=clamp(shelf + (1.-shelf)*smoothstep(.16,.79,ledge*.78+weather*.34),0.,1.);
	float fine = grit(local_p.xz*43. + local_p.y*18.0);
	float ridge = grit(vec2(local_p.x * 2.7+local_p.z*3.7, local_p.y*10.4));
	float large = grit(local_p.xz*2.2);
	float worn = smoothstep(.52,.80,large)*smoothstep(.91,2.06,local_p.z);
	float rock_chip = grit(vec2(local_p.x*3.2+local_p.z*4.3,local_p.z*4.8-local_p.y*1.1));
	base = mix(vec3(.18,.19,.23)*(0.64+rock_chip*.66),base,snow);
	float grit_amount = mix(.21,.09,snow);
	base = mix(base,vec3(.45,.42,.39),worn*snow*.47);
	float print = tracks(local_p.xz,vec2(1.20,2.11),.38)*hoof_disturbance_0+
		tracks(local_p.xz,vec2(5.35,2.11),-.36)*hoof_disturbance_1;
	ALBEDO = base*(.94+(fine-.50)*grit_amount+(ridge-.50)*mix(.39,.08,snow))*(1.-clamp(print*snow*.43,0.,.45));
	ROUGHNESS = .91;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm

func _peak_marker(parent: Node3D) -> void:
	var marker := Node3D.new()
	marker.name = "SummitPennant"
	marker.position = Vector3(5.85,-.09,-1.22)
	parent.add_child(marker)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#684832")
	var pole := MeshInstance3D.new()
	var dowel := CylinderMesh.new()
	dowel.top_radius = .033
	dowel.bottom_radius = .069
	dowel.height = 2.76
	dowel.radial_segments = 9
	dowel.material = wood
	pole.mesh = dowel
	pole.position.y = 1.38
	marker.add_child(pole)
	var finial := MeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radial_segments = 8
	bead.rings = 4
	bead.radius = .09
	bead.height = .20
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#eec779")
	brass.roughness = .56
	bead.material = brass
	finial.mesh = bead
	finial.position.y = 2.8
	marker.add_child(finial)
	_pennant = MeshInstance3D.new()
	_pennant.position.y = 2.59
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color("#af483c")
	var scarlet := Color("#dc6545")
	var a := Vector3.ZERO
	var b := Vector3(.46,-.046,.16)
	var c := Vector3(.91,-.092,.035)
	var d := Vector3(1.32,-.15,-.13)
	var tail := Vector3(1.07,-.24,-.03)
	var lower := Vector3(1.31,-.35,-.17)
	var e := Vector3(.90,-.39,.025)
	var f := Vector3(.45,-.43,.13)
	var g := Vector3(0,-.52,0)
	_face(face,a,g,b,red);_face(face,b,g,f,scarlet)
	_face(face,b,f,c,scarlet);_face(face,c,f,e,red)
	_face(face,c,e,tail,scarlet);_face(face,c,tail,d,red);_face(face,tail,e,lower,red)
	face.generate_normals()
	var fabric := StandardMaterial3D.new()
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	fabric.vertex_color_use_as_albedo = true
	fabric.vertex_color_is_srgb = true
	fabric.roughness = .94
	_pennant.mesh = face.commit()
	_pennant.material_override = fabric
	marker.add_child(_pennant)

func _sky_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/title_alpine_sky.gdshader")
	material.set_shader_parameter("far_photo",load("res://assets/scenery/west_alpine_parallax/MountDeborah.webp"))
	material.set_shader_parameter("near_photo",load("res://assets/scenery/glacier_parallax/FarTitlis.webp"))
	return material
