extends Control
## Isolated title theater: these decorative actors never enter the live game.
## The host owns save policy, game starts, settings, and controller assignments.
const SCENERY := preload("res://scripts/title_scenery.gd")
const STIFFLES := preload("res://assets/models/stiffles.glb")
const LARRY := preload("res://assets/models/larry.glb")
const HONEY := preload("res://assets/models/props/honey_jar.glb")
const JUI_BUSH := preload("res://assets/models/props/jui_bush.glb")
const JUI_BERRY := preload("res://assets/models/props/jui_berry.glb")
const TITLE_POWERS := ["honey", "giant", "gloves"]
const WORDMARK := preload("res://scripts/title_beveled_wordmark.gd")
const LOWER_WORDMARK := preload("res://scripts/title_lower_wordmark.gd")
const MASCOT := preload("res://scripts/title_menu_mascot.gd")
const AMBER := Color("#ffd07e")
const IVORY := Color("#f8ead2")
const PALE := Color("#b8cee0")
const INTRO_SECONDS := 2.18
const LETTER_Z := 1.16
const LETTER_Y := 1.48
const STIFFLES_HOME := 1.82
const LARRY_HOME := 4.92
var play_button: Button
var load_button: Button
var settings_button: Button
var update_button: Button
var quit_button: Button
var _update_note: Label
var _update_progress: ProgressBar
var _updater: Updater
var _can_restart: Callable
var seats: Label
var _menu: VBoxContainer
var _focus_order: Array[Button] = []
var _camera: Camera3D
var _stage: SubViewport
var _theater: SubViewportContainer
var _veil: ColorRect
var _trail_rule: ColorRect
var _menu_badge: Label
var _key_help: Label
var _camp_glow: OmniLight3D
var _wind_marks: ShaderMaterial
var _creek_material: ShaderMaterial
var _drift_ice: MeshInstance3D
var _larry_watch := 0.0
var _larry_was_watching := false
var _playful_seat := -1
var _playful_left := 0.0
var _rock_states: Array[Dictionary] = []
var _focus_mascot: MASCOT
var _patrol := PackedFloat32Array([0.,0.])
var _actor_clips: Array[StringName] = [&"", &""]
var _next_track := PackedFloat32Array([.32,.63])
var _loose_stone: MeshInstance3D
var _loose_origin: Vector3
var _tipped_once := false
var _stumble := 0.0
var _jui_bush: Node3D
var _jui_berry: Node3D
var _jui_start: Vector3
var _jui_target: Vector3
var _jui_round := -1
var _jui_seat := 0
var _jui_thrown := -1.0
var _buff := ""
var _buff_started := -1.0
var _prank_at := -1.0
var _prank_push := Vector3.ZERO
var _prank_count := 0
var _jui_sparks: CPUParticles3D
var _stiffles: Node3D
var _larry: Node3D
var _jar: Node3D
var _pennant: MeshInstance3D
var _pennant_fabric: ShaderMaterial
var _motes: Array[MeshInstance3D] = []
var _new_cb: Callable
var _load_cb: Callable
var _settings_cb: Callable
var _online_cb: Callable
var _quit_cb: Callable
var online_button: Button
var _input_enabled := true
var _save_available := false
var _viewport_shown := false
var _intro_elapsed := 0.0
var _intro_done := false
var _move_from := Vector3.ZERO
var _look_from := Vector3.ZERO
var _move_to := Vector3.ZERO
var _look_to := Vector3.ZERO
var _end_fov := 42.0
var _shot_clock := 0.0
var _portrait_stage := false
var _carrier_track := Vector3.ZERO
var _letter_perches: Array[MeshInstance3D] = []
var _observed_ground: MeshInstance3D
var _hoof_stamps: Array[PackedVector2Array] = [PackedVector2Array(),PackedVector2Array()]
var _pushed_at := PackedFloat32Array([-1.,-1.])
var _peak_ground: ShaderMaterial
var _powder_puffs: Array[CPUParticles3D] = []
var _landing_dust: Array[CPUParticles3D] = []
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


func configure(new_cb: Callable, load_cb: Callable, settings_cb: Callable, online_cb: Callable = Callable(), quit_cb: Callable = Callable()) -> void:
	_new_cb = new_cb
	_load_cb = load_cb
	_settings_cb = settings_cb
	_online_cb = online_cb
	_quit_cb = quit_cb

func bind_updater(service: Updater, can_restart: Callable) -> void:
	if is_instance_valid(_updater) and _updater.changed.is_connected(_refresh_update_offer):
		_updater.changed.disconnect(_refresh_update_offer)
	_updater = service
	_can_restart = can_restart
	if is_instance_valid(_updater):
		_updater.changed.connect(_refresh_update_offer)
	_refresh_update_offer()


func _refresh_update_offer() -> void:
	if not is_instance_valid(update_button):
		return
	var stage := _updater.state if is_instance_valid(_updater) else ""
	var show_offer := is_instance_valid(_updater) and not _updater.uses_play_store() \
		and not _updater.offer.is_empty() and stage in ["available", "downloading", "verifying", "ready", "restarting", "failed", "manual"]
	var had_focus := get_viewport().gui_get_focus_owner() == update_button
	update_button.visible = show_offer
	update_button.disabled = not show_offer or stage in ["downloading", "verifying", "restarting"]
	if show_offer:
		update_button.text = {
			"available": "Update to v%s" % _updater.offer.get("version", "?"),
			"downloading": "Downloading…",
			"verifying": "Verifying…",
			"ready": "Restart to Update",
			"restarting": "Restarting…",
			"failed": "Retry Update",
			"manual": "Get Update on GitHub",
		}[stage]
		_update_note.text = _updater.note
		_update_progress.value = _updater.progress
	_update_note.visible = show_offer and stage != "available" and not _update_note.text.is_empty()
	_update_progress.visible = show_offer and stage in ["downloading", "verifying", "ready", "restarting"]
	if had_focus and update_button.disabled and _menu.is_visible_in_tree():
		settings_button.grab_focus()
	_link_menu_focus()
	_layout.call_deferred()


func _run_update_action() -> void:
	if not is_instance_valid(_updater) or not update_button.is_visible_in_tree() or update_button.disabled:
		return
	match _updater.state:
		"available", "failed":
			_updater.update()
		"ready":
			_updater.install_and_restart(_can_restart)
		"manual":
			_updater.open_releases()


func _link_menu_focus() -> void:
	var active: Array[Button] = []
	for button in _focus_order:
		if button.visible and not button.disabled:
			active.append(button)
	for i in active.size():
		var b := active[i]
		b.focus_neighbor_top = b.get_path_to(active[posmod(i-1, active.size())])
		b.focus_neighbor_bottom = b.get_path_to(active[posmod(i+1, active.size())])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)


func refresh_menu(has_save: bool, slots: PackedInt32Array) -> void:
	_save_available = has_save
	if not is_instance_valid(load_button):
		return
	var previous := get_viewport().gui_get_focus_owner()
	load_button.disabled = not has_save
	_link_menu_focus()
	if _menu.visible and previous == load_button and load_button.disabled:
		play_button.grab_focus()
	var joined := PackedStringArray()
	for slot: int in range(1, 6):
		joined.append("P%d %s" % [slot, "✓" if slots.has(slot) else "○"])
	seats.text = "  ·  ".join(joined)

func set_menu_active(active: bool) -> void:
	_input_enabled = active
	_menu.visible = active and _intro_done
	if is_instance_valid(_focus_mascot):
		_focus_mascot.set_active(_menu.visible)
	if _menu.visible and is_visible_in_tree():
		play_button.grab_focus()

func activate_focused() -> void:
	if not _input_enabled or not _intro_done or not is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner() as Button
	if not _focus_order.has(focused) or focused.disabled or not focused.is_visible_in_tree():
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
		if not _focus_order[pos].disabled and _focus_order[pos].is_visible_in_tree():
			_focus_order[pos].grab_focus()
			return

## True only for the single input which completes an in-progress intro.
## The host consumes it before activating New, Load, or Settings.
func skip_intro() -> bool:
	if _intro_done or not is_visible_in_tree():
		return false
	_end_intro()
	return true

## Poke the performers without selecting anything. Stage-space points are
## mapped to the Control so portrait and reduced render density both work.
func poke_performer(pixel: Vector2) -> bool:
	if not _intro_done or not _input_enabled or not _viewport_shown or size.x<1.0:
		return false
	if _menu.get_global_rect().has_point(pixel):
		return false
	var stage_point := (pixel-global_position)/size*Vector2(_stage.size)
	var best := INF
	var hit := -1
	for i in 2:
		var actor := _stiffles if i==0 else _larry
		var at := actor.global_position+Vector3.UP*(.95 if i==0 else 1.12)
		if _camera.is_position_behind(at):
			continue
		var d := _camera.unproject_position(at).distance_to(stage_point)
		if d<best and d<float(_stage.size.y)*.083:
			best=d
			hit=i
	if hit<0:
		return false
	_playful_seat=hit
	_playful_left=.73
	_play(_stiffles if hit==0 else _larry,&"startled" if hit==0 else &"laugh")
	return true


func _end_intro() -> void:
	_intro_done = true
	_intro_elapsed = INTRO_SECONDS
	_frame_camera(1.0)
	set_menu_active(_input_enabled)
	if _menu.visible:
		_menu.modulate.a = 0.0
		var arrival := _menu.position
		_menu.position += Vector2(0.0,8.0)
		var reveal := create_tween().set_parallel(true)
		reveal.tween_property(_menu,"modulate:a",1.0,.24)
		reveal.tween_property(_menu,"position",arrival,.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _create_menu() -> void:
	_veil = ColorRect.new()
	_veil.mouse_filter = MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := Shader.new()
	shade.code = """
shader_type canvas_item;
uniform bool portrait = false;
void fragment() {
	float fade = portrait ? smoothstep(.53, .96, UV.y) : pow(1.0 - UV.x, 4.2)*smoothstep(.26,.80,UV.y);
	float edges = smoothstep(.43, .77, length((UV-.5)*vec2(1.1,.9)))*.28;
	COLOR = vec4(.045,.048,.064, clamp(fade*.76+edges,0.0,.78));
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
	_menu_badge = _text("◆    SUMMIT TRAIL", 16, AMBER)
	_menu_badge.name = "TrailMarker"
	_menu.add_child(_menu_badge)
	_trail_rule = ColorRect.new()
	_trail_rule.color = Color("#bf8f54")
	_trail_rule.color.a = .78
	_trail_rule.custom_minimum_size.y = 1
	_trail_rule.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_child(_trail_rule)
	play_button = _button("New Game", "new", func(): if _new_cb.is_valid(): _new_cb.call())
	play_button.name = "NewGame"
	load_button = _button("Load Game", "load", func(): if _load_cb.is_valid(): _load_cb.call())
	load_button.name = "LoadGame"
	online_button = _button("Online Co-op", "coop", func(): if _online_cb.is_valid(): _online_cb.call())
	online_button.name = "OnlineCoop"
	settings_button = _button("Settings", "gear", func(): if _settings_cb.is_valid(): _settings_cb.call())
	settings_button.name = "Settings"
	update_button = _button("Update", "update", _run_update_action)
	update_button.name = "UpdateButton"
	update_button.hide()
	_update_note = _text("", 14, PALE)
	_update_note.name = "UpdateStatus"
	_update_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_note.hide()
	_menu.add_child(_update_note)
	_update_progress = ProgressBar.new()
	_update_progress.name = "UpdateProgress"
	_update_progress.max_value = 1.
	_update_progress.step = .001
	_update_progress.show_percentage = true
	_update_progress.custom_minimum_size.y = 21.
	_update_progress.mouse_filter = MOUSE_FILTER_IGNORE
	_update_progress.hide()
	_menu.add_child(_update_progress)
	quit_button = _button("Quit Game", "quit", func(): if _quit_cb.is_valid(): _quit_cb.call())
	quit_button.name = "QuitGame"
	var party_rule := ColorRect.new()
	party_rule.color = Color("#bf8f54")
	party_rule.color.a = .50
	party_rule.custom_minimum_size.y = 1
	party_rule.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_child(party_rule)
	_menu.add_child(_text("LOCAL PARTY", 13, AMBER))
	seats = _text("", 17, IVORY)
	seats.name = "JoinedSeats"
	_menu.add_child(seats)
	_key_help = _text("A joins a seat   •   P1 leads", 13, PALE)
	_menu.add_child(_key_help)
	_link_menu_focus()
	_refresh_update_offer()

	_focus_mascot = MASCOT.new().setup(_menu,false)
	add_child(_focus_mascot)
	_focus_mascot.set_active(false)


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

func _button(s: String, pictogram: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.icon = _marker_icon(pictogram)
	b.expand_icon = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 49
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_constant_override("icon_max_width",28)
	b.add_theme_constant_override("h_separation",15)
	b.add_theme_stylebox_override("normal", _skin(Color("#2c2520"), Color("#a47a50"),.52))
	b.add_theme_stylebox_override("hover", _skin(Color("#463429"), AMBER,.83))
	b.add_theme_stylebox_override("focus", _skin(Color("#503726"), AMBER,.77, 2))
	b.add_theme_stylebox_override("pressed", _skin(Color("#654129"), AMBER,.9, 3))
	b.add_theme_stylebox_override("disabled", _skin(Color("#272728"), Color("#977653"),.37))
	b.add_theme_color_override("font_color", IVORY)
	b.add_theme_color_override("font_focus_color", Color("#ffdb97"))
	b.add_theme_color_override("font_hover_color", Color("#ffdb97"))
	b.add_theme_color_override("font_disabled_color", Color("#b5a89b"))
	b.add_theme_color_override("icon_disabled_color",Color(.7,.65,.62,.66))
	b.pressed.connect(cb)
	b.mouse_entered.connect(func():
		if _input_enabled and _intro_done and not b.disabled:
			b.grab_focus())
	_menu.add_child(b)
	_focus_order.append(b)
	return b


func _marker_icon(kind: String) -> Texture2D:
	var paths := {
		"new":"M3 22l8-14 4 7 3-5 7 12M9 13l2 2 2-2",
		"load":"M5 6h16v16H5zM8 6V3h10v3M9 11h8m-8 5h8",
		"coop":"M7 10a4 4 0 1 0 0-8a4 4 0 1 0 0 8Zm14 0a4 4 0 1 0 0-8a4 4 0 1 0 0 8ZM1 22c1-11 11-11 13 0m0 0c2-11 12-11 13 0",
		"update":"M14 3v15m-6-6l6 6 6-6M4 20v4h20v-4",
		"quit":"M12 3H5v22h7M14 14h12m-6-6 6 6-6 6",
		"gear":"M14 3v5m0 12v5M3 14h5m12 0h5M6 6l4 4m8 8l4 4M6 22l4-4m8-8l4-4M14 8a6 6 0 1 0 0 12 6 6 0 0 0 0-12Z",
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="0 0 28 28"><path fill="none" stroke="#eed2a1" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" d="%s"/></svg>' % str(paths[kind])
	var img := Image.new()
	if img.load_svg_from_string(svg,1.5)!=OK:
		return null
	return ImageTexture.create_from_image(img)


func _skin(fill: Color, edge: Color, alpha: float, lead := 1) -> StyleBoxFlat:
	var m := StyleBoxFlat.new()
	m.bg_color = Color(fill,alpha)
	m.border_color = Color(edge,.8 if lead>1 else .43)
	m.border_width_left = lead
	m.border_width_bottom = 1
	m.corner_radius_top_right = 8
	m.corner_radius_bottom_right = 8
	m.content_margin_left = 12
	m.content_margin_right = 17
	return m

func _layout() -> void:
	if not is_instance_valid(_camera) or size.x < 20.0 or size.y < 20.0:
		return
	var portrait := size.x / size.y < 1.13
	_portrait_stage = portrait
	(_veil.material as ShaderMaterial).set_shader_parameter("portrait", portrait)
	var width := minf(330.0, size.x*.255) if not portrait else minf(size.x*.76, 350.0)
	var max_menu_height := maxf(120., size.y - (48. if portrait else size.y*.12))
	var fit_height := max_menu_height / maxf(1., _menu.get_combined_minimum_size().y)
	var scale_ui := clampf(minf(minf(size.y / (760.0 if portrait else 540.0), width/320.),fit_height),.25,1.0)
	_menu.scale = Vector2.ONE * scale_ui
	_menu.custom_minimum_size.x = 320.
	_menu.size.x = 320.
	var height := _menu.get_combined_minimum_size().y*scale_ui
	_menu.position = Vector2((size.x-320.*scale_ui)*.5,maxf(12.,size.y-height-24.)) if portrait else Vector2(size.x*.044,maxf(12.,size.y-height-size.y*.063))
	_theater.stretch_shrink = maxi(1, ceili(maxf(size.x/1360.,size.y/900.)))
	_end_fov = 44.5 if portrait else 38.0
	var portrait_back := clampf(.625*18.3/maxf(.29,size.x/size.y),12.3,34.0)
	_move_to = Vector3(3.32,3.68,portrait_back) if portrait else Vector3(.78,3.28,12.30)
	_look_to = Vector3(3.32,-.82,.13) if portrait else Vector3(1.33,1.34,-.13)
	_move_from = Vector3(2.52,2.84,portrait_back-1.25) if portrait else Vector3(-2.35,1.19,8.88)
	_look_from = Vector3(3.18,-.48,.38) if portrait else Vector3(2.47,1.47,1.30)
	_frame_camera(1.0 if _intro_done else clampf(_intro_elapsed/INTRO_SECONDS,0.,1.))

func _frame_camera(t: float) -> void:
	# Ease into the same gentle orbit used after the options appear; there is
	# no locked reverse angle, cut, or camera stall at the reveal.
	var blend := t*t*(3.0-2.0*t)
	var wave := _shot_clock*.37
	var accent := .62 if _portrait_stage else 1.0
	var orbit := Vector3(.86*sin(wave)*accent,.15*sin(wave*.62),.32*(1.0-cos(wave)))
	_camera.position = _move_from.lerp(_move_to,blend)+orbit
	_camera.fov = lerpf(_end_fov+8.,_end_fov,blend)
	_camera.look_at(_look_from.lerp(_look_to,blend)+Vector3(
		.21*(1.0-blend)*sin(wave),0.,0.)+_carrier_track+Vector3(.30*orbit.x,0.,0.))
	_camera.rotate_object_local(Vector3.BACK,.022*(1.0-blend)+.010*sin(wave))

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
	env.ambient_light_color = Color("#b8d5ee")
	env.ambient_light_energy = 0.72
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.sky_material = _sky_material()
	env.sky = sky
	env_node.environment = env
	world.add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36.,43.,0.)
	sun.light_color = Color("#fff1d8")
	sun.light_energy = 1.08
	# The small coat details on the imported rigs remain readable on handheld.
	sun.shadow_enabled = not OS.has_feature("android")
	sun.directional_shadow_max_distance = 25.
	world.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-24.,-146.,0.)
	rim.light_color = Color("#a9d4fd")
	rim.light_energy = .26
	world.add_child(rim)
	_camera = Camera3D.new()
	_camera.name = "PeakCamera"
	world.add_child(_camera)
	_camera.current = true
	_cliff(world)
	SCENERY.build(world, _hill_height)
	_foreground_creek(world)
	_peak_marker(world)
	_title_sculpture(world)
	_peak_grass(world)
	_summit_snow(world)
	_summit_wind_marks(world)
	_stiffles = _actor(world, STIFFLES, Vector3(-.50,_hill_height(-.50,3.02)+.03,3.02), .38, 1.61)
	_larry = _actor(world, LARRY, Vector3(6.43,_hill_height(6.43,3.44)+.03,3.44), -.36, 2.06)
	_jar = _actor(world, HONEY, Vector3(3.28,_hill_height(3.28,.52)+.055,.52), .32, .47)
	_title_jui(world)
	_camp_glow = OmniLight3D.new()
	_camp_glow.name = "HoneyBounce"
	_camp_glow.light_color = Color("#ffd18a")
	_camp_glow.light_energy = .48
	_camp_glow.omni_range = 2.75
	_camp_glow.omni_attenuation = 1.7
	_camp_glow.position = Vector3(3.28,.87,1.93)
	world.add_child(_camp_glow)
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
	_step_stones(dt)
	_update_launch_tracks()
	_pennant_fabric.set_shader_parameter("gust_clock",_shot_clock)
	_wind_marks.set_shader_parameter("gust_clock",_shot_clock)
	_peak_ground.set_shader_parameter("gust_clock",_shot_clock)
	_creek_step(dt)
	_walkaround(dt)
	_jui_step(dt)
	_follow_title_players(dt)
	if not _intro_done:
		_intro_elapsed=minf(INTRO_SECONDS,_intro_elapsed+dt)
		_frame_camera(_intro_elapsed/INTRO_SECONDS)
		if _intro_elapsed>=INTRO_SECONDS:
			_end_intro()
	else:
		_frame_camera(1.0)
	for i in _motes.size():
		var p := fposmod(_shot_clock*.31+float(i)/_motes.size(),1.)
		var scale := sin(PI*p)*(.52+float(i%3)*.27)
		_motes[i].scale = Vector3.ONE*scale
		_motes[i].position = Vector3(3.28+.49*sin(p*4.+i),1.15+p*1.3,.52+.32*cos(p*4.8+i))


func _title_jui(world: Node3D) -> void:
	var at := Vector3(.22,_hill_height(.22,4.01),4.01)
	_jui_bush=_actor(world,JUI_BUSH,at,-.36,1.23)
	_jui_bush.name="SummitJuiJuiBush"
	_jui_berry=_actor(world,JUI_BERRY,at,0.0,.32)
	_jui_berry.name="TitleJuiPowerup"
	_jui_berry.hide()
	_jui_sparks=CPUParticles3D.new()
	_jui_sparks.name="TitlePowerImpact"
	_jui_sparks.emitting=false
	_jui_sparks.one_shot=true
	_jui_sparks.amount=18
	_jui_sparks.lifetime=.53
	_jui_sparks.explosiveness=.96
	_jui_sparks.spread=105.0
	_jui_sparks.direction=Vector3.UP
	_jui_sparks.initial_velocity_min=.95
	_jui_sparks.initial_velocity_max=2.9
	_jui_sparks.gravity=Vector3(0.0,-3.7,0.0)
	var fleck := StandardMaterial3D.new()
	fleck.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	fleck.vertex_color_use_as_albedo=true
	var chip := BoxMesh.new()
	chip.size=Vector3(.07,.026,.026)
	chip.material=fleck
	_jui_sparks.mesh=chip
	world.add_child(_jui_sparks)


func _power_burst(at: Vector3, tint: Color) -> void:
	_jui_sparks.position=at
	_jui_sparks.color=tint
	_jui_sparks.restart()


func _jui_step(dt: float) -> void:
	# A closed title vignette, not a game PowerUp: no save, input, or session side effects.
	var round_index := floori(_shot_clock/8.5)
	var phase := fposmod(_shot_clock,8.5)
	if round_index!=_jui_round and phase>=.55 and _buff.is_empty():
		_jui_round=round_index
		_jui_seat=round_index%2
		var t := float(_patrol[_jui_seat])
		var guessed := _patrol_point(_jui_seat,t+.61*(1.0-(.96*_larry_watch if _jui_seat==1 else 0.0)))
		_jui_target=Vector3(guessed.x,_hill_height(guessed.x,guessed.y)+.14,guessed.y)
		_jui_start=_jui_bush.position+Vector3(.08,.96,-.11)
		_jui_thrown=_shot_clock
		_jui_berry.show()
		_jui_berry.position=_jui_start
		_jui_berry.rotation=Vector3.ZERO
	var flight := _shot_clock-_jui_thrown
	var rustle := sin(flight*23.0)*.14*exp(-flight*4.7) if flight>=0.0 and _jui_round>=0 else 0.0
	_jui_bush.rotation.z=.024*sin(_shot_clock*2.0)+rustle
	var lead := _stiffles if _jui_seat==0 else _larry
	var other := _larry if _jui_seat==0 else _stiffles
	if _jui_berry.visible:
		var u := clampf(flight/.56,0.,1.)
		_jui_berry.position=_jui_start.lerp(_jui_target,u)+Vector3.UP*(sin(PI*u)*.48)
		_jui_berry.rotation+=Vector3(4.3,2.9,.8)*dt
		var distance := (_jui_berry.position-lead.position)*Vector3(1.0,0.0,1.0)
		if u>.90 and distance.length()<.43:
			_jui_berry.hide()
			_buff=TITLE_POWERS[_jui_round%TITLE_POWERS.size()]
			_buff_started=_shot_clock
			_prank_at=-1.0
			if _buff=="gloves":
				var powers: Script = load("res://scripts/powers.gd")
				powers._mount_glove_gear(lead,lead.get_child(0),"stiffles" if _jui_seat==0 else "larry")
			_power_burst(lead.position+Vector3.UP*.75,Color("#ffd064") if _buff=="honey" else Color("#a1d6ff") if _buff=="giant" else Color("#ff8d6b"))
		elif flight>1.65:
			_jui_berry.hide()
	if _buff.is_empty():
		return
	var age := _shot_clock-_buff_started
	var gap := (other.position-lead.position)*Vector3(1.0,0.0,1.0)
	if _intro_done and age>.36 and age<1.85 and _prank_at<0. and gap.length()<1.62:
		_prank_at=_shot_clock
		_prank_push=gap.normalized() if gap.length()>.01 else Vector3.RIGHT
		_prank_count+=1
		_power_burst((lead.position+other.position)*.5+Vector3.UP*.76,Color("#fff1d0"))
	if _prank_at>=0.0:
		var hit := _shot_clock-_prank_at
		if hit<.73:
			var lunge := sin(PI*clampf(hit/.55,0,1))
			var recoil := sin(PI*clampf((hit-.065)/.65,0,1))
			lead.rotation.y=lerp_angle(lead.rotation.y,atan2(_prank_push.x,_prank_push.z),lunge)
			lead.rotation.x+=lunge*.49
			lead.position+=_prank_push*lunge*.31
			other.position+=_prank_push*recoil*.51+Vector3.UP*recoil*.22
			other.rotation.z+=recoil*.83
		elif hit<1.24:
			var payback := sin(PI*clampf((hit-.73)/.51,0,1))
			other.rotation.y=lerp_angle(other.rotation.y,atan2(-_prank_push.x,-_prank_push.z),payback)
			other.rotation.x+=payback*.42
			other.position-=_prank_push*payback*.23
			lead.rotation.z-=payback*.55
			lead.position.y+=payback*.19
	if age>2.36:
		if _buff=="gloves":
			var powers: Script = load("res://scripts/powers.gd")
			powers._gloves_off(lead)
		_buff=""


func _patrol_point(i: int, seconds: float) -> Vector2:
	var phase := seconds*TAU/(8.5 if i==0 else 8.8)
	if i==0:
		var right := smoothstep(.81,.98,-cos(phase))
		var x := 3.02-3.52*cos(phase)
		var z := 3.10-.33*sin(phase)
		if is_instance_valid(_loose_stone) and seconds<8.5:
			z=lerpf(z,_loose_origin.z+.46,right*.93)
			x=lerpf(x,_loose_origin.x-.15,right*.87)
		return Vector2(x,z)
	return Vector2(3.43+2.98*cos(phase+.14),3.35+.28*sin(phase+.14))


func _walkaround(dt: float) -> void:
	for i in 2:
		var actor := _stiffles if i==0 else _larry
		var watch := _larry_watch if i==1 and _buff.is_empty() else 0.0
		var poke := _playful_left>0.0 and i==_playful_seat
		var pace := (1.0-.96*watch)*(.33 if poke else 1.0)
		if i==0 and _stumble>0.0:
			pace*=.71
		var powered := i==_jui_seat and not _buff.is_empty()
		if powered and _buff=="honey":
			pace*=1.32
		_patrol[i]+=dt*pace
		var t := float(_patrol[i])
		var at := _patrol_point(i,t)
		var direction := (_patrol_point(i,t+.038)-_patrol_point(i,t-.038))/.076
		if i==0 and not _tipped_once and t>3.55 and at.distance_to(Vector2(_loose_origin.x,_loose_origin.z))<.62:
			_topple_loose_stone()
		var hop_t := fposmod(t,8.5)
		var optional_hop := sin(PI*clampf((hop_t-5.36)/.48,0.0,1.0))*.28 if i==0 else 0.0
		var cover_ground := _hill_height(at.x,at.y)
		actor.position=Vector3(at.x,cover_ground+.033+optional_hop,at.y)
		var moving_yaw := atan2(direction.x,direction.y)
		if watch>.005:
			var ice := _drift_ice.position-actor.position
			moving_yaw=lerp_angle(moving_yaw,atan2(ice.x,ice.z),watch)
		actor.rotation.y=lerp_angle(actor.rotation.y,moving_yaw,1.0-exp(-11.4*dt))
		actor.rotation.x=.078*minf(1.0,direction.length()/2.8)*(1.0-watch)+watch*.091
		actor.rotation.z=.12*sin(t*1.25)*(1.0-watch)
		actor.scale=Vector3.ONE
		if powered:
			var age := _shot_clock-_buff_started
			var weight := smoothstep(0.0,.22,age)*(1.0-smoothstep(1.85,2.36,age))
			if _buff=="giant":
				actor.scale=Vector3.ONE*(1.0+.55*weight)
			elif _buff=="honey":
				if _intro_done: actor.position.y+=absf(sin(age*12.0))*.14*weight
				actor.rotation.z+=sin(age*12.0)*.23*weight
		var clip: StringName = &"run" if direction.length()>1.45 else &"walk"
		if watch>.42:clip=&"sniff"
		elif i==0 and _stumble>0.0:
			clip=&"startled"
			var recoil := sin(PI*clampf(_stumble/.65,0.0,1.0))
			actor.rotation.z+=recoil*.63
			actor.position.y+=.14*recoil
		elif optional_hop>.012:clip=&"hop"
		var gag_age := _shot_clock-_prank_at
		if _prank_at>=0.0 and not _buff.is_empty() and gag_age<1.24:
			if gag_age<.65:
				clip=(&"jab" if _buff=="gloves" else &"headbutt") if powered else &"startled"
			elif gag_age>.73:
				clip=&"startled" if powered else &"headbutt"
		if not poke and clip!=_actor_clips[i]:
			_play(actor,clip)
			_actor_clips[i]=clip
		if poke:
			var t_poke := 1.0-_playful_left/.73
			actor.position.y+=sin(t_poke*PI)*.23
			actor.rotation.y+=sin(t_poke*TAU)*dt*1.8
			_actor_clips[i]=&""
		if t>=_next_track[i] and watch<.45 and optional_hop<.01:
			_lay_hoof_tracks(i,actor)
			if not _hoof_stamps[i].is_empty():
				_pushed_at[i]=_shot_clock
			_next_track[i]=t+1.58
	_stumble=maxf(0.0,_stumble-dt)
	_playful_left=maxf(0.0,_playful_left-dt)
	_jar.rotation.z=sin(_shot_clock*2.8)*.033
	_camp_glow.light_energy=.46+.035*sin(_shot_clock*4.0)


func _topple_loose_stone() -> void:
	if not is_instance_valid(_loose_stone):
		return
	_tipped_once=true
	_stumble=.65
	_tap_stone(_loose_stone,1.30,1.0)
	for state in _rock_states:
		if state.glyph==_loose_stone:
			state.fall_age=.0
			break
	if _landing_dust.size()>0:
		_landing_dust[0].position=_loose_stone.position+Vector3(.13,.20,.06)
		_landing_dust[0].restart()


func _follow_title_players(dt: float) -> void:
	var midpoint := (_stiffles.position+_larry.position)*.5
	var mark_center := Vector3((STIFFLES_HOME+LARRY_HOME)*.5,LETTER_Y,LETTER_Z)
	var offset := midpoint-mark_center
	var goal := Vector3(clampf(offset.x,-.38,.38)*.35,clampf(offset.y,-.7,.52)*.21,clampf(offset.z,-.75,.77)*.19)
	_carrier_track = _carrier_track.lerp(goal,1.0-exp(-2.25*dt))

func _title_sculpture(parent: Node3D) -> void:
	var words := Node3D.new()
	words.name = "SummitTitleLetters"
	parent.add_child(words)
	var material := _sandstone_finish(Color("#675444"),Color("#be935b"))
	_carve_glyph_row(words,WORDMARK.make(),material,true)
	var below := Node3D.new()
	below.name = "SummitLowerLetters"
	parent.add_child(below)
	_carve_glyph_row(below,LOWER_WORDMARK.make(),_sandstone_finish(Color("#71563b"),Color("#c7a577")),false)

func _carve_glyph_row(words: Node3D, glyphs: ArrayMesh, material: ShaderMaterial, upper: bool) -> void:
	var sources := []
	for side in glyphs.get_surface_count():
		sources.append(glyphs.surface_get_arrays(side))
	var v: PackedVector3Array = sources[0][Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = sources[0][Mesh.ARRAY_NORMAL]
	# Weld by position (not normal) to locate the 14 baked connected glyphs.
	# It also splits the last R and Y, whose horizontal bounds overlap.
	var groups := {}
	var points := {}
	for source: Array in sources:
		var ix: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		for cursor in range(0,ix.size(),3):
			for k in range(3):
				var a := v[ix[cursor+k]]
				var b := v[ix[cursor+(k+1)%3]]
				if not points.has(a):
					points[a]=[]
				points[a].append(b)
	var roots := []
	for point: Vector3 in points:
		if groups.has(point):
			continue
		var group := roots.size()
		var pile: Array[Vector3] = [point]
		groups[point] = group
		var lo := point.x
		while not pile.is_empty():
			var current: Vector3 = pile.pop_back()
			lo=minf(lo,current.x)
			for other: Vector3 in points[current]:
				if not groups.has(other):
					groups[other]=group
					pile.append(other)
		roots.append([lo,group])
	roots.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	var by_group := {}
	for i in roots.size():
		by_group[roots[i][1]]=i
	var builders: Array[SurfaceTool] = []
	var mins := PackedFloat32Array()
	var maxes := PackedFloat32Array()
	var bottoms := PackedFloat32Array()
	for i in roots.size():
		var build := SurfaceTool.new()
		build.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.set_material(material)
		builders.append(build)
		mins.append(INF)
		maxes.append(-INF)
		bottoms.append(INF)
	for point: Vector3 in points:
		var i: int = by_group[groups[point]]
		mins[i]=minf(mins[i],point.x)
		maxes[i]=maxf(maxes[i],point.x)
		bottoms[i]=minf(bottoms[i],point.y)
	for source: Array in sources:
		var ix: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		for id: int in ix:
			var q := v[id]
			var i: int = by_group[groups[q]]
			var pivot := (mins[i]+maxes[i])*.5
			# Preserve the readable carved outline while giving the front/back
			# an uneven chiseled face across existing bevel subdivisions.
			var at := q*Vector3(12.3,8.7,10.2)+Vector3(float(i)*5.73,0.0,float(i)*.384)
			var chip := sin(at.x+at.y*.89+at.z*.26)*cos(at.z*.62-at.y*.97) + .32*cos(at.x*2.21-at.y*1.39+at.z*2.77)
			var grit := sin(at.x*4.43+at.z*.61)*cos(at.y*3.75-at.z*2.07)
			q.x += (chip*.016+grit*.006)*(.40 if upper and i in [4,10] else 1.0)-pivot
			q.y += (chip*.028+grit*.008)*(.30 if upper and i in [4,10] else 1.0)-bottoms[i]
			q.z += (chip*.045+grit*.008)*(1.0 if upper else .72)
			builders[i].set_color(Color(1.,1.,1.,1.))
			builders[i].set_normal(n[id])
			builders[i].add_vertex(q)
	var dents := [.12,.066,.212,.136,.09,.195,.068,.154,.202,.108,.076,.12,.238,.16,.124]
	var sidelean := [-.105,.090,-.10,.117,-.052,.172,-.109,.10,-.113,.046,.044,-.040,-.263,.048,.101]
	var setback := [.084,-.122,.062,-.052,.026,.15,-.094,.155,.087,.12,-.024,.070,.128,-.050,.08]
	var row_z := LETTER_Z if upper else 2.14
	for i in builders.size():
		var glyph := MeshInstance3D.new()
		glyph.name = "QuarriedGlyph%02d" % i
		glyph.mesh = builders[i].commit()
		var x := (mins[i]+maxes[i])*.5+3.30+(i-float(builders.size()-1)*.5)*(.018 if upper else .008)
		if upper and i==12:
			x-=.124
		if upper and i==13:
			x+=.045
		var variation: int = i%15
		var tilt := float(sidelean[variation])*(1.0 if upper else -.62)
		glyph.rotation = Vector3(-.11 if upper and i==12 else .058*sin(i*2.),.11*sin(i*5.),tilt)
		glyph.position = Vector3(x,_hill_height(x,row_z)-float(dents[variation])*(1.0 if upper else .47),row_z+float(setback[variation])*(1.0 if upper else .47))
		glyph.set_instance_shader_parameter("quarry_seed",float(i+(0 if upper else 21))*.739)
		words.add_child(glyph)
		_rock_states.append({"glyph":glyph,"rest":glyph.rotation,"bend":Vector2.ZERO,
			"rate":Vector2.ZERO,"origin":glyph.position,"sink":0.0,"vertical":0.0,
			"upper":upper,"index":i,"tension":70.0+float(i%5)*8.5})
		if not upper and i==builders.size()-1:
			_loose_stone=glyph
			_loose_origin=glyph.position
		if upper and (i==4 or i==10):
			_letter_perches.append(glyph)


## Keep the stone base sunk in the hill. Each letter rocks on its own
## foot under a small landing impulse and passes a weaker nudge along its row.
func _tap_stone(hit: MeshInstance3D, strength: float, side: float) -> void:
	var at := -1
	for i in _rock_states.size():
		if _rock_states[i].glyph == hit:
			at=i
			break
	if at<0:
		return
	for i in _rock_states.size():
		var state: Dictionary = _rock_states[i]
		if state.upper!=_rock_states[at].upper:
			continue
		var distance: int = absi(state.index-_rock_states[at].index)
		if distance>2:
			continue
		var falloff := [1.0,.42,.15][distance] as float
		state.rate=(state.rate as Vector2)+Vector2(-1.12*strength,1.52*strength*side)*falloff
		state.vertical=float(state.vertical)-1.46*strength*falloff


func _step_stones(dt: float) -> void:
	# Damped semi-implicit spring, clamped substeps for slow phones.
	var time := minf(dt,.075)
	var steps := maxi(1,ceili(time*120.0))
	var step := time/steps
	for s: Dictionary in _rock_states:
		var bend: Vector2=s.bend
		var rate: Vector2=s.rate
		var sink := float(s.sink)
		var vertical := float(s.vertical)
		if s.has("fall_age"):
			var age := minf(float(s.fall_age)+time,1.3)
			s.fall_age=age
			var progress := smoothstep(.02,.65,age)
			var bounce := sin(clampf((age-.64)/.26,0.,1.)*PI)*.105
			var stone := s.glyph as MeshInstance3D
			stone.rotation=(s.rest as Vector3)+Vector3(.19*progress,0.0,-1.27*progress+bounce)
			stone.position=(s.origin as Vector3)+Vector3(.18*progress,.067*progress+.045*bounce,.08*progress)
			continue
		if bend.length_squared()+rate.length_squared()+sink*sink+vertical*vertical<.00000004:
			if bend != Vector2.ZERO or sink != 0.0:
				(s.glyph as MeshInstance3D).rotation=s.rest
				(s.glyph as MeshInstance3D).position=s.origin
				s.bend=Vector2.ZERO
				s.rate=Vector2.ZERO
				s.sink=0.0
				s.vertical=0.0
			continue
		for i in steps:
			rate+=(-bend*float(s.tension)-rate*6.6)*step
			bend=(bend+rate*step).limit_length(.122)
			vertical+=(-sink*121.0-vertical*7.4)*step
			sink=clampf(sink+vertical*step,-.123,.039)
		s.bend=bend
		s.rate=rate
		s.sink=sink
		s.vertical=vertical
		(s.glyph as MeshInstance3D).rotation=(s.rest as Vector3)+Vector3(bend.x,0.0,bend.y)
		(s.glyph as MeshInstance3D).position=(s.origin as Vector3)+Vector3(0.0,sink,.10*bend.x)


func _perch_y(seat: int, x: float, z: float) -> float:
	var glyph := _letter_perches[seat]
	var normal := glyph.basis.y.normalized()
	var crown := glyph.position + glyph.basis.y*(glyph.mesh.get_aabb().end.y-.018)
	return crown.y-(normal.x*(x-crown.x)+normal.z*(z-crown.z))/normal.y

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
instance uniform float quarry_seed = 0.0;
float hs(vec3 p) {
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
float grain3(vec3 p) {
	vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	float low=mix(mix(hs(i),hs(i+vec3(1,0,0)),f.x),mix(hs(i+vec3(0,1,0)),hs(i+vec3(1,1,0)),f.x),f.y);
	float high=mix(mix(hs(i+vec3(0,0,1)),hs(i+vec3(1,0,1)),f.x),mix(hs(i+vec3(0,1,1)),hs(i+vec3(1,1,1)),f.x),f.y);
	return mix(low,high,f.z);
}
vec2 nearest_stone(vec2 q) {
	vec2 i=floor(q),f=fract(q), result=vec2(20.);
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 t=vec2(float(x),float(y));
			vec2 e=t+vec2(hs(vec3(i+t,1.)),hs(vec3(i+t,4.)))*.87-f;
			float d=dot(e,e);
			result=vec2(min(d,result.x),min(max(d,result.x),result.y));
		}
	}
	return result;
}
void vertex() { stone_pos=VERTEX; stone_normal=NORMAL; }
void fragment() {
	vec3 p=stone_pos+vec3(quarry_seed*.71,quarry_seed*.407,quarry_seed*.53);
	vec3 warped=p+vec3(grain3(p*3.9),grain3(p*3.6+7.4),grain3(p*5.3+12.3))*.19;
	float rock_mass=grain3(warped*3.15)+grain3(warped*9.4)*.45;
	float grain=grain3(warped*42.3)*.66+grain3(p*138.4)*.34;
	vec2 split=nearest_stone(vec2(warped.x+warped.z*.59,warped.y+warped.z*.43)*5.75);
	float wedge=(1.-smoothstep(.005,.125,split.y-split.x))*smoothstep(.38,.72,grain3(warped*4.3+8.6));
	float chips=smoothstep(.61,.79,grain3(warped*24.7))*(.45+.55*grain3(p*9.4));
	vec3 tri=pow(abs(normalize(stone_normal)),vec3(3.4));
	tri/=max(.001,tri.x+tri.y+tri.z);
	// Rotated tri-planar projections use different offsets, scales and warp
	// for each face and each glyph. The scan supplies fragments, not stripes.
	vec2 tx=mat2(vec2(.78,.63),vec2(-.63,.78))*warped.zy*.98;
	vec2 ty=mat2(vec2(.51,-.86),vec2(.86,.51))*warped.xz*1.21;
	vec2 tz=mat2(vec2(.93,.37),vec2(-.37,.93))*warped.xy*1.06;
	vec3 albedo=texture(quarry_color,tx).rgb*tri.x+texture(quarry_color,ty).rgb*tri.y+texture(quarry_color,tz).rgb*tri.z;
	float photo=texture(quarry_relief,tx).g*tri.x+texture(quarry_relief,ty).g*tri.y+texture(quarry_relief,tz).g*tri.z;
	float mineral=dot(albedo,vec3(.2126,.7152,.0722));
	float ochre=smoothstep(.45,1.04,rock_mass+mineral*.27);
	float grime=(1.-smoothstep(-.03,.25,stone_pos.y+grain3(p*18.)*.077))*(.43+.45*grain);
	float crust=smoothstep(.58,.83,rock_mass+grain*.17)*smoothstep(.26,.81,abs(stone_normal.y)+grain*.25);
	vec3 stone=mix(warm_low.rgb,warm_high.rgb,ochre);
	stone=mix(stone,vec3(.46,.431,.374),crust*.38);
	stone=mix(stone,stone*(.54+1.36*mineral),.78);
	stone=mix(stone,vec3(.126,.091,.067),grime*.52);
	ALBEDO=stone*(.79+grain*.34+chips*.17-wedge*.22);
	METALLIC=0.0;
	ROUGHNESS=.98;
	SPECULAR=.14;
	float relief=(photo-.5)*.010+rock_mass*.021+grain*.004+chips*.006-wedge*.010;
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

func _lay_hoof_tracks(seat: int, actor: Node3D) -> void:
	var rigs := actor.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():
		return
	var bones: Skeleton3D = rigs[0]
	var stamp := PackedVector2Array()
	for bone_name in [&"FL_hoof",&"FR_hoof",&"BL_hoof",&"BR_hoof"]:
		var index := bones.find_bone(bone_name)
		if index < 0:
			return
		var at := bones.to_global(bones.get_bone_global_pose(index).origin)
		# The pose is sampled while the actor is still on the launch pad.
		# Prevent any stray ungrounded point from reading as a snow contact.
		if absf(at.y-_hill_height(at.x,at.z))>.35:
			return
		stamp.append(Vector2(at.x,at.z))
	_hoof_stamps[seat]=stamp
	_peak_ground.set_shader_parameter("prints_%d_front" % seat,Vector4(stamp[0].x,stamp[0].y,stamp[1].x,stamp[1].y))
	_peak_ground.set_shader_parameter("prints_%d_back" % seat,Vector4(stamp[2].x,stamp[2].y,stamp[3].x,stamp[3].y))

func _update_launch_tracks() -> void:
	for i in 2:
		if _hoof_stamps[i].size()!=4:
			continue
		var strength := .54
		if _pushed_at[i]>=0.0:
			var age := _shot_clock-_pushed_at[i]
			strength=1.0-smoothstep(2.35,10.2,age)
		_peak_ground.set_shader_parameter("hoof_disturbance_%d" % i,strength)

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
		puff.position = Vector3(1.20 if i==0 else 5.35,.11,3.21)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(puff)
		_powder_puffs.append(puff)
	for seat in 2:
		var dust := CPUParticles3D.new()
		dust.name = "StoneLandingFlurry%d" % seat
		dust.amount = 12
		dust.one_shot = true
		dust.emitting = false
		dust.explosiveness = .97
		dust.lifetime = .42
		dust.mesh = quad
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents = Vector3(.24,.020,.18)
		dust.direction = Vector3(.75,.44,.16)
		dust.gravity = Vector3(.22,-1.15,0.0)
		dust.spread = 47.0
		dust.initial_velocity_min = .52
		dust.initial_velocity_max = 1.18
		dust.scale_amount_min = .29
		dust.scale_amount_max = .61
		dust.color_ramp = age
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(dust)
		_landing_dust.append(dust)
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

## Tapered world-space ribbons; no sprites or dynamic sky cubemap.
## Thin angular brushstrokes high up, broken powder strokes on the ground.
func _summit_wind_marks(parent: Node3D) -> void:
	var ink := Shader.new()
	ink.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform float gust_clock = 0.;
varying float seed;
varying float high;
void vertex() {
	seed=UV2.x;
	high=UV2.y;
	float gust=sin(gust_clock*2.30-UV.x*6.24+seed*6.1);
	VERTEX.y+=gust*mix(.023,.29,high);
}
void fragment() {
	float p=fract(UV.x*.74-gust_clock*mix(.57,.32,high)+seed);
	float pulse=smoothstep(.08,.26,p)*(1.-smoothstep(.57,.91,p));
	float width=(1.-smoothstep(.08,.48,abs(UV.y-.50)));
	float taper=smoothstep(.02,.19,UV.x)*(1.-smoothstep(.78,.99,UV.x));
	float breaks=.52+.48*sin(UV.x*54.+seed*33.);
	ALBEDO=mix(vec3(.83,.92,1.),vec3(.72,.91,1.0),high);
	ALPHA=pulse*width*taper*mix(.54*(.63+.37*breaks),.50,high);
}
"""
	_wind_marks=ShaderMaterial.new()
	_wind_marks.shader=ink
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_material(_wind_marks)
	for strand in 15:
		var high := strand<7
		var seed := fposmod(float(strand)*.381966+.17,1.0)
		for seg in 27:
			for corner: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
				var u := (float(seg)+corner.x)/27.0
				var taper := pow(maxf(0.0,sin(PI*u)),.68)
				var x := (-17.0+33.0*u+seed*8.0) if high else (-3.0+13.0*u+(seed-.5)*1.5)
				var z := -14.0-float(strand)*2.1 if high else 3.03+float(strand-7)*.51+.24*sin(u*TAU+seed*5.)
				var width := (.135+.044*seed) if high else (.064+.044*seed)
				var y := (2.78+float(strand)*.66+1.13*sin(u*2.8+seed*5.0)+u*.73) if high else _hill_height(x,z)+.064+sin(u*3.7+seed*5.)*.024
				y += (corner.y-.5)*taper*width
				shape.set_uv(Vector2(u,corner.y))
				shape.set_uv2(Vector2(seed,1.0 if high else 0.0))
				shape.set_normal(Vector3.BACK)
				shape.add_vertex(Vector3(x,y,z))
	var marks := MeshInstance3D.new()
	marks.name="SkyAndSnowWindWhips"
	marks.mesh=shape.commit()
	marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(marks)


func _creek_z(x: float) -> float:
	return 4.47+.25*sin((x-.45)*.49)-.087*sin(x*.99)


func _creek_y(x: float) -> float:
	return -.30-(x+1.25)*.029


func _creek_width(x: float) -> float:
	return .355+.063*sin(x*.88)+.041*sin(x*1.66+.7)


func _foreground_creek(parent: Node3D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_draw_never;
uniform float flow_clock = 0.;
void vertex() {
	VERTEX.y += sin(UV.x*129.0 + UV.y*13.0 - flow_clock*3.5)*.008;
}
void fragment() {
	float z=min(UV.y,1.-UV.y);
	float a=sin(UV.x*262.0+3.1*sin(UV.y*15.+UV.x*8.)-flow_clock*5.7);
	float b=sin(UV.x*192.0-UV.y*18.7-flow_clock*3.6);
	float fine=pow(max(0.,a*.61+b*.39),5.);
	float offset=sin(UV.x*181.-flow_clock*5.4)*.032;
	float edge=(1.-smoothstep(.015,.155,z+offset))*(.36+.46*pow(max(0.,a),2.));
	float end_fade=smoothstep(.0,.056,UV.x)*(1.-smoothstep(.942,1.,UV.x));
	vec3 water=mix(vec3(.059,.24,.29),vec3(.21,.49,.56),.53-fine*.25);
	ALBEDO=mix(water,vec3(.77,.90,.94),edge*.48+fine*.46);
	ROUGHNESS=.23;
	SPECULAR=.63;
	NORMAL=normalize(NORMAL+vec3(a*.039,b*.012,b*.036));
	ALPHA=end_fade*(.74+fine*.10+edge*.095);
}
"""
	_creek_material=ShaderMaterial.new()
	_creek_material.shader=shader
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	water.set_material(_creek_material)
	for i in 97:
		for offset: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			var u := (float(i)+offset.x)/97.0
			var x := lerpf(-8.5,15.2,u)
			water.set_uv(Vector2(u,offset.y))
			water.set_normal(Vector3.UP)
			water.add_vertex(Vector3(x,_creek_y(x),_creek_z(x)+(offset.y*2.-1.)*_creek_width(x)*.96))
	var channel := MeshInstance3D.new()
	channel.name = "OneForegroundCreek"
	channel.mesh = water.commit()
	channel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(channel)
	var shard := SurfaceTool.new()
	shard.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = [Vector3(-.22,.007,-.12),Vector3(-.091,.012,-.191),Vector3(.19,.006,-.12),
		Vector3(.221,.003,.069),Vector3(.081,.009,.156),Vector3(-.153,.014,.125)]
	var crown := Vector3(-.024,.099,-.029)
	for i in rim.size():
		_face(shard, rim[i],rim[(i+1)%rim.size()],crown,Color("#a9cfe0").lerp(Color("#e2f5f6"),float(i%3)*.26))
		_face(shard, Vector3(0,-.068,0),rim[(i+1)%rim.size()],rim[i],Color("#7ab2cc"))
	shard.generate_normals()
	var ice_mat := StandardMaterial3D.new()
	ice_mat.vertex_color_use_as_albedo=true
	ice_mat.albedo_color=Color("#c0e9ff")
	ice_mat.roughness=.29
	ice_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_drift_ice=MeshInstance3D.new()
	_drift_ice.name="DriftingCreekIce"
	_drift_ice.mesh=shard.commit()
	_drift_ice.material_override=ice_mat
	_drift_ice.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drift_ice.hide()
	parent.add_child(_drift_ice)


func _creek_step(dt: float) -> void:
	_creek_material.set_shader_parameter("flow_clock",_shot_clock)
	var pass_time := fposmod(_shot_clock+1.02,14.8)
	_drift_ice.visible=pass_time<8.65
	var x := lerpf(-8.15,14.85,clampf(pass_time/8.65,0.,1.))
	_drift_ice.position=Vector3(x,_creek_y(x)+.028+.018*sin(pass_time*4.4),_creek_z(x)+.115*sin(pass_time*3.4))
	_drift_ice.rotation=Vector3(.075*sin(pass_time*3.),pass_time*.87,.105*sin(pass_time*3.9+.6))
	var look := _intro_done and _drift_ice.visible and x>2.05 and x<10.8 and _playful_left<=0.0
	_larry_watch=lerpf(_larry_watch,1.0 if look else 0.0,1.0-exp(-6.3*dt))
	if look and not _larry_was_watching:
		_play(_larry,&"sniff")
	elif not look and _larry_was_watching:
		_actor_clips[1]=&""
	_larry_was_watching=look


func _hill_height(x: float, z: float) -> float:
	var dx := x-3.25
	var radial := Vector2(dx/7.3,(z+.45)/4.8).length()
	var slope := maxf(0.,radial-.76)
	var guard := smoothstep(0.0,.83,slope)
	var contour := .56*sin(dx*.34-z*.27)*cos(z*.27)+.42*sin(dx*.21+z*.49)+.44*cos(dx*.32+z*.16)
	# Oblique bedding planes cut through the west shoulder. Fractured faces
	# and narrower runnels interrupt the natural continuous snowfall mantle.
	var bedding := dx*.34+z*.57
	var steps := floorf(bedding+.5*sin(z*.4)) + smoothstep(.30,.79,fposmod(bedding+.5*sin(z*.4),1.0))
	var slabs := (steps-bedding)*.59 + .19*sin(dx*1.42-z*1.07)*cos(z*.56)
	var cuts := pow(maxf(0.,cos(dx*.66+z*.41+.78*sin(z*.29))),5.)*.71
	var strata := smoothstep(.5,3.5,absf(dx))+smoothstep(3.1,6.7,absf(z))*.58
	var lee := smoothstep(-.50,.90,sin(dx*.46+z*.71))*smoothstep(.39,1.4,slope)*.39
	# A continuous rock bedding shelf, not a rectangular type stand:
	# upper glyphs seat into its crown while the lower course sits at the toe.
	var lip := 1.65+.10*sin(dx*1.03)+.056*sin(dx*3.42)
	var rim := (1.-smoothstep(lip-.17,lip+.36,z))*smoothstep(-1.85,-.63,z)
	var crown := .76+.048*cos(dx*.86)+.036*sin(dx*2.82)
	var shelf := rim*crown*(1.-smoothstep(3.02,4.31,absf(dx)))
	var raw := -2.08*pow(slope,1.31)+guard*(contour+(slabs-cuts*.50)*strata+lee)+shelf
	var from_water := absf(z-_creek_z(x))
	var width := _creek_width(x)
	if x>-9.6 and x<16.3 and from_water<width+.68:
		var wet_y := _creek_y(x)
		var cut := smoothstep(width*.51,width+.19,from_water)
		var bank := wet_y-.176+.26*cut
		var side := (1.-smoothstep(width+.07,width+.68,from_water))*smoothstep(-9.6,-8.1,x)*(1.-smoothstep(14.7,16.3,x))
		return lerpf(raw,bank,side)
	return raw

func _hill_normal(x: float, z: float) -> Vector3:
	var dx := (_hill_height(x+.13,z)-_hill_height(x-.13,z))/.26
	var dz := (_hill_height(x,z+.13)-_hill_height(x,z-.13))/.26
	return Vector3(-dx,1.,-dz).normalized()

func _cliff(parent: Node3D) -> void:
	# Denser summit samples preserve real steps and runoff cuts near the
	# camera, then fan out to the same continuous mountain shoulders.
	const SIDE_X := 91
	const SIDE_Z := 117
	const MID := 45.0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(SIDE_X*SIDE_Z)
	normals.resize(vertices.size())
	colors.resize(vertices.size())
	var snow := Color("#dedee4")
	var granite := Color("#77808c")
	for j in SIDE_Z:
		for i in SIDE_X:
			var u := (i-MID)/MID
			var v := (float(j)-58.0)/58.0
			var x := 3.22 + 41.30*(u*.12+signf(u)*pow(absf(u),1.79)*.88)
			var z := 40.02*(v*.12+signf(v)*pow(absf(v),1.79)*.88)
			var y := _hill_height(x,z)
			var normal := _hill_normal(x,z)
			var k := j*SIDE_X+i
			vertices[k] = Vector3(x,y,z)
			normals[k] = normal
			colors[k] = granite.lerp(snow,smoothstep(.52,.97,normal.y))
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
	# Reuse the actual authored rock art, split into two inexpensive batches.
	# The larger outcrops follow the bedding line and are buried into the hill.
	var slabs: Array[Vector3] = [
		Vector3(-3.7,4.0,2.02),Vector3(-2.46,2.94,1.23),Vector3(7.83,3.85,1.84),
		Vector3(8.90,2.49,1.45),Vector3(9.97,1.93,1.54),Vector3(-4.4,-3.9,1.55),
		Vector3(-2.9,-4.62,1.19),Vector3(7.16,-2.49,1.20),Vector3(8.41,-3.18,1.56),
		Vector3(7.15,6.88,1.35),Vector3(-4.27,6.48,1.50),
	]
	_embed_rocks(parent,preload("res://assets/models/kit/rocks_a.glb"),slabs,"LeewardBedrock",.81)
	var chips: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1809
	for i in 39:
		var at := float(i)*2.39996
		var r := rng.randf_range(.62,1.75)
		var x := 3.18+cos(at)*6.42*r
		var z := sin(at)*4.78*r
		if x > -.26 and x < 6.79 and z>-.88 and z<2.74:
			continue
		chips.append(Vector3(x,z,rng.randf_range(.39,1.10)))
	_embed_rocks(parent,preload("res://assets/models/kit/boulders.glb"),chips,"EmbeddedSummitScree",1.0)
	# Three snow-catching clusters, including nearer silhouettes to make the
	# dolly reveal real depth. Keep the footholds and both carved rows clear.
	var scrub: Array[Vector3] = [
		Vector3(-1.63,4.44,1.03),Vector3(-2.50,3.91,1.22),Vector3(-.94,4.78,.70),
		Vector3(7.25,4.06,1.11),Vector3(7.88,3.76,1.24),Vector3(7.97,2.86,.71),
		Vector3(1.32,-2.02,.75),Vector3(2.14,-2.22,.65),Vector3(5.06,-2.42,.91),
	]
	_embed_rocks(parent,preload("res://assets/models/kit/bush_snow.glb"),scrub,"SnowCatchingSummitScrub",.78)
	var grit_bank: Array[Vector3] = []
	for k in 39:
		var side := -1.0 if k%2==0 else 1.0
		var x := 3.25 + side*rng.randf_range(2.15,5.22)
		var z := rng.randf_range(2.99,6.80)
		grit_bank.append(Vector3(x,z,rng.randf_range(.14,.49)))
	_embed_rocks(parent,preload("res://assets/models/kit/rocks_c.glb"),grit_bank,"MeltEdgeGravel",.72)

func _embed_rocks(parent: Node3D, art: PackedScene, plots: Array[Vector3], label: String, tall: float) -> void:
	var asset := art.instantiate()
	var render := asset as MeshInstance3D
	if not render:
		var meshes := asset.find_children("*","MeshInstance3D",true,false)
		if not meshes.is_empty():
			render = meshes[0] as MeshInstance3D
	if not render or not render.mesh:
		asset.free()
		return
	var model := render.mesh
	var scatter := MultiMesh.new()
	scatter.transform_format = MultiMesh.TRANSFORM_3D
	scatter.mesh = model
	scatter.instance_count = plots.size()
	for i in plots.size():
		var at := plots[i]
		var width := at.z / maxf(model.get_aabb().size.x,model.get_aabb().size.z)
		if absf(at.y-_creek_z(at.x))<_creek_width(at.x)+.090:
			at.y=_creek_z(at.x)+_creek_width(at.x)+.21+(i%3)*.096
		var slope := _hill_normal(at.x,at.y)
		var r := Vector3.RIGHT.slide(slope).normalized()
		var basis := Basis(r,slope,r.cross(slope)).rotated(slope,.53 + float(i%3)*.24)
		basis = basis.scaled(Vector3(width,width*tall,width))
		var embedded_y := _hill_height(at.x,at.y)- model.get_aabb().size.y*width*tall*.37
		scatter.set_instance_transform(i,Transform3D(basis,Vector3(at.x,embedded_y,at.y)))
	asset.free()
	var stones := MultiMeshInstance3D.new()
	stones.name = label
	stones.multimesh = scatter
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
uniform float gust_clock=0.;
uniform float hoof_disturbance_0=0.;
uniform float hoof_disturbance_1=0.;
uniform vec4 prints_0_front=vec4(100.);
uniform vec4 prints_0_back=vec4(100.);
uniform vec4 prints_1_front=vec4(100.);
uniform vec4 prints_1_back=vec4(100.);
uniform sampler2D wind_snow_color: source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D wind_snow_height: filter_linear_mipmap,repeat_enable;
uniform sampler2D footing_color: source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stratum_color : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stratum_relief : filter_linear_mipmap,repeat_enable;
float hash(vec2 p) { return fract(sin(dot(p,vec2(120.0,317.0)))*43758.5); }
float grit(vec2 p) {
	vec2 c = floor(p), t = fract(p); t = t*t*(3.0-2.0*t);
	return mix(mix(hash(c),hash(c+vec2(1,0)),t.x),mix(hash(c+vec2(0,1)),hash(c+vec2(1,1)),t.x),t.y);
}
// Rounded, partially submerged stones cut into the existing terrain material.
// Return pebble silhouette, pebble relief, and a stable per-stone tint.
vec3 bank_pebbles(vec2 p) {
	vec2 cell=floor(p);
	vec2 local=fract(p);
	float closest=8.;
	float shade=.5;
	for (int j=-1; j<=1; j++) {
		for (int i=-1; i<=1; i++) {
			vec2 offset=vec2(float(i),float(j));
			vec2 key=cell+offset;
			float a=hash(key+vec2(13.1,71.4));
			float b=hash(key+vec2(53.6,6.7));
			vec2 delta=local-offset-vec2(.23+.54*a,.23+.54*b);
			float angle=a*6.2831853;
			delta=vec2(cos(angle)*delta.x+sin(angle)*delta.y,
			          -sin(angle)*delta.x+cos(angle)*delta.y);
			float size_scale=.78+.38*hash(key+vec2(5.4,19.7));
			float d=length(delta*vec2(.87,1.19))/size_scale;
			if (d<closest) {
				closest=d;
				shade=hash(key+vec2(48.9,23.1));
			}
		}
	}
	float shape=1.-smoothstep(.32,.49,closest);
	float crown=pow(1.-smoothstep(.05,.48,closest),.81);
	return vec3(shape,crown,shade);
}
float cloven(vec2 p, vec2 center, float yaw, float extra) {
	vec2 d=(p-center)*extra;
	d=vec2(d.x*cos(yaw)+d.y*sin(yaw),-d.x*sin(yaw)+d.y*cos(yaw));
	float left=length(vec2((d.x-.040)/.038,(d.y+.004)/.108));
	float right=length(vec2((d.x+.040)/.038,(d.y-.005)/.098));
	return 1.-smoothstep(.65,1.22,min(left,right));
}
float tracks(vec2 p,vec4 front,vec4 back,float yaw,float outline) {
	return max(max(cloven(p,front.xy,yaw,outline),cloven(p,front.zw,yaw,outline)),
		max(cloven(p,back.xy,yaw,outline),cloven(p,back.zw,yaw,outline)));
}
void vertex(){ local_p=VERTEX; hill_n=NORMAL; }
void fragment() {
	vec3 p=local_p;
	vec3 norm=normalize(hill_n);
	vec3 tri=pow(abs(norm),vec3(4.));
	tri/=max(dot(tri,vec3(1.)),.001);
	vec3 rock_scan=texture(stratum_color,p.zy*.77).rgb*tri.x+
		texture(stratum_color,p.xz*.77).rgb*tri.y+texture(stratum_color,p.xy*.77).rgb*tri.z;
	float stone_h=texture(stratum_relief,p.zy*.77).r*tri.x+
		texture(stratum_relief,p.xz*.77).r*tri.y+texture(stratum_relief,p.xy*.77).r*tri.z;
	vec2 slip=vec2(p.x*.91+p.z*.31,p.z*.93-p.x*.22);
	float wind=grit(slip*vec2(.63,1.33));
	float crevices=grit(slip*vec2(2.9,4.4));
	float ripple=.5+.5*sin(slip.y*21.+grit(slip*2.1)*8.);
	float crystal=grit(p.xz*63.);
	float wear=grit(slip*.98);
	float upper=smoothstep(.57,.95,norm.y);
	float lee=smoothstep(.28,.70,wind)*smoothstep(.08,.64,crevices);
	float snow=smoothstep(.42,.73,upper*.64+lee*.29+.13*stone_h);
	// Shallow, wind-stripped mineral pockets stay sparse across the top.
	float gravel=smoothstep(.61,.83,wear+crevices*.20)*smoothstep(.06,.30,norm.y);
	snow *= 1.-gravel*.73;
	float scan=dot(rock_scan,vec3(.2126,.7152,.0722));
	float bed=.5+.5*sin((p.y*.71+p.x*.18-p.z*.12)*31.+stone_h*5.);
	vec3 footing=texture(footing_color,slip*.93).rgb;
	vec3 rocky=mix(vec3(.098,.109,.128),vec3(.30,.27,.24),.41+.51*scan)*(.74+.24*bed+.21*stone_h);
	rocky=mix(rocky,footing*.59,smoothstep(.25,.83,crevices)*.40);
	// Blended broad loam, packed path and angular pea gravel with true relief.
	vec2 across=vec2(-slip.y*.81+slip.x*.45,slip.x*.84+slip.y*.49);
	vec3 crumb=texture(footing_color,across*2.38+vec2(.28,1.73)).rgb;
	float grain=grit(across*37.);
	float aggregate=grit(across*vec2(18.3,15.7))*.73+grit(slip*57.)*.27;
	float stone_bits=smoothstep(.62,.82,aggregate)*smoothstep(.24,.63,grit(across*5.3));
	float ruts=pow(.5+.5*sin(slip.y*5.9+grit(slip*vec2(.27,1.8))*3.9),3.);
	float damp=smoothstep(.54,.81,grit(slip*vec2(1.8,.77))*.60+ruts*.40);
	vec3 wet=mix(vec3(.061,.051,.045),vec3(.199,.167,.131),wear*.72+crevices*.20);
	vec3 dry=mix(vec3(.149,.117,.086),vec3(.373,.312,.228),.29+wear*.48);
	vec3 soil=mix(dry,wet,damp*.71)*(.65+.54*grain)+mix(footing,crumb,.44)*.17;
	soil=mix(soil,rock_scan*vec3(.65,.65,.68),stone_bits*.82);
	float dirt_relief=.026*stone_bits+.006*grain+dot(crumb,vec3(.27,.55,.18))*.028-.007*damp;
	// Same bend and width as the foreground water and the bank cut above.
	float creek_z=4.47+.25*sin((p.x-.45)*.49)-.087*sin(p.x*.99);
	float creek_half=.355+.063*sin(p.x*.88)+.041*sin(p.x*1.66+.7);
	float edge=abs(p.z-creek_z)-creek_half*.96;
	float wet_bank=0.;
	float creek_gravel=0.;
	if (edge>-.21 && edge<.81 && p.x>-8.8 && p.x<15.5) {
		float active_end=smoothstep(-8.8,-7.2,p.x)*(1.-smoothstep(13.9,15.5,p.x));
		float patches=.60*grit(vec2(p.x*.79,p.z*2.9))+.40*grit(slip*4.4);
		float inner=smoothstep(-.21,-.045,edge);
		float outer=1.-smoothstep(.18,.61,edge-(patches-.50)*.29);
		creek_gravel=inner*outer*active_end*(.64+.36*patches);
		wet_bank=(1.-smoothstep(.035,.33,edge))*inner*active_end;
		vec3 stone=bank_pebbles(vec2(p.x,edge)*9.2+vec2(32.87,12.94));
		float small=grit(slip*vec2(46.2,43.8));
		float rough=grit(slip*19.0);
		vec3 rounded=mix(vec3(.103,.141,.160),vec3(.47,.478,.443),stone.z);
		rounded=mix(rounded,rock_scan*.94+crumb*.18,.33);
		rounded*=.83+.26*small+.20*stone.y;
		vec3 interstitial=mix(soil*.74,vec3(.229,.215,.184)*(.68+.52*small),.56+.22*rough);
		vec3 shingle=mix(interstitial,rounded,stone.x*(.75+.24*patches));
		soil=mix(soil,shingle*(1.-wet_bank*.32),creek_gravel);
		dirt_relief+=creek_gravel*(.032*stone.y+.008*(small-.5));
	}

	vec2 snow_coords=slip*vec2(1.18,1.64);
	vec3 authored=texture(wind_snow_color,snow_coords).rgb;
	float granules=texture(wind_snow_height,snow_coords).r;
	vec3 powder=mix(vec3(.63,.70,.77),vec3(.82,.85,.90),wind)*(.87+.10*ripple+.05*crystal+.11*granules);
	powder=mix(powder,authored*.91,.48);
	float mulch = (1.-smoothstep(.20,.68,min(abs(p.z-1.16),abs(p.z-2.06))+.20*crevices))*smoothstep(-.22,.05,p.x)*(1.-smoothstep(6.59,6.88,p.x));
		float grain_edge=grit(across*13.1);
	snow*=1.-mulch*(.67+.22*grain_edge);
	snow*=1.-creek_gravel*(.44+.39*wet_bank)*(.71+.29*grain_edge);
	soil=mix(soil,soil*.66+vec3(.025,.019,.015),mulch*.74);
	float drift_flow=grit(vec2(slip.x*.73-gust_clock*.61,slip.y*7.8+gust_clock*.065));
	float gust_gate=.51+.49*sin(gust_clock*1.93+slip.x*.72);
	float drift=smoothstep(.64,.87,drift_flow)*gust_gate*upper*pow(snow,1.7);
	powder=mix(powder,powder*1.17+vec3(.016,.023,.032),drift*.74);
	vec3 live=mix(mix(rocky,soil,gravel*.79),powder,snow);
	float print=tracks(p.xz,prints_0_front,prints_0_back,.38,1.)*hoof_disturbance_0+
		tracks(p.xz,prints_1_front,prints_1_back,-.36,1.)*hoof_disturbance_1;
	float rim=tracks(p.xz,prints_0_front,prints_0_back,.38,.73)*hoof_disturbance_0+
		tracks(p.xz,prints_1_front,prints_1_back,-.36,.73)*hoof_disturbance_1;
	ALBEDO=live*(1.-clamp(print*snow*.58,0.,.58))+vec3(.14,.155,.18)*snow*max(0.,rim-print);
	ROUGHNESS=mix(.95-damp*.29-wet_bank*.31,.97,snow);
	float relief=mix(stone_h*.021+bed*.003+dirt_relief,granules*.022+crystal*.0004+ripple*.0042,snow)-print*.015+max(0.,rim-print)*.003;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX),n=normalize(NORMAL);
	vec3 sx=cross(dy,n), sy=cross(n,dx);
	float det=dot(dx,sx);
	NORMAL=normalize(max(abs(det),.000001)*n-sign(det)*(dFdx(relief)*sx+dFdy(relief)*sy));
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("stratum_color",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	sm.set_shader_parameter("footing_color",preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp"))
	sm.set_shader_parameter("wind_snow_color",preload("res://assets/textures/painted/snow.png"))
	sm.set_shader_parameter("wind_snow_height",preload("res://assets/textures/painted/snow_h.png"))
	sm.set_shader_parameter("stratum_relief",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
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
	_pennant.name = "PinnedWovenSummitPennant"
	_pennant.position = Vector3(.038,2.64,0.)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 32
	const ROWS := 12
	for u in COLS:
		for v in ROWS:
			var a := Vector2(float(u)/COLS,float(v)/ROWS)
			var b := Vector2(float(u+1)/COLS,float(v)/ROWS)
			var c := Vector2(float(u+1)/COLS,float(v+1)/ROWS)
			var d := Vector2(float(u)/COLS,float(v+1)/ROWS)
			for uv: Vector2 in [a,b,c,a,c,d]:
				cloth.set_uv(uv)
				cloth.set_normal(Vector3.BACK)
				cloth.add_vertex(Vector3(uv.x*1.65,-uv.y*.68,0.))
	cloth.index()
	_pennant.mesh = cloth.commit()
	# GPU-style pinned cloth: the seam has zero displacement and gusts
	# travel down the woven sheet as folds, not as a rigid transform.
	_pennant_fabric = _woven_cloth()
	_pennant.material_override = _pennant_fabric
	_pennant.custom_aabb = AABB(Vector3(-.06,-1.18,-.74),Vector3(1.87,1.51,1.48))
	marker.add_child(_pennant)
	for y in [2.59,2.08]:
		var lashing := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = .039
		ring.outer_radius = .061
		ring.ring_segments = 12
		ring.rings = 8
		ring.material = wood
		lashing.mesh = ring
		lashing.position.y = y
		marker.add_child(lashing)

func _woven_cloth() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float gust_clock=0.;
varying vec3 folds_world;
float cloth_gust() {
	return .59+.25*sin(gust_clock*2.09)+.14*sin(gust_clock*4.4+.7);
}
vec3 drape(vec2 uv) {
	float u=uv.x, v=uv.y;
	float wind=cloth_gust();
	float env=u*u*(3.-2.*u);
	float flag_edge=smoothstep(.73,1.,u);
	float notch=(1.-abs(v*2.-1.))*.28*flag_edge;
	float fold=sin(u*9.5-gust_clock*(4.8+wind*.75)+v*2.75)*(.078+.093*wind);
	float hem=sin(u*24.7-gust_clock*8.47+v*4.6)*.042*flag_edge;
	float pleat=.044*sin(u*18.1-gust_clock*5.8-v*8.5);
	float x=1.67*u-notch - env*(1.-wind)*.23 - env*fold*fold*.93;
	float y=-.68*v+env*(-.31+.28*wind)+flag_edge*.085*(v-.35) +
		env*sin(u*8.3-gust_clock*4.25+v*2.6)*.105;
	float z=env*(fold+hem+pleat+.043*sin(v*11.-gust_clock*3.1));
	return vec3(x,y,z);
}
void vertex() {
	vec2 st=UV;
	vec3 p=drape(st);
	vec3 du=drape(st+vec2(.002,0.))-drape(st-vec2(.002,0.));
	vec3 dv=drape(st+vec2(0.,.002))-drape(st-vec2(0.,.002));
	VERTEX=p;
	NORMAL=normalize(cross(dv,du));
	folds_world=p;
}
void fragment() {
	float warp=sin(UV.x*628.318);
	float weft=sin(UV.y*402.12);
	float weave=warp*weft;
	float fleck=.64+.36*sin(UV.x*341.8+sin(UV.y*287.2)*2.8);
	vec3 wool=mix(vec3(.17,.036,.023),vec3(.56,.104,.044),.84+weave*.054);
	float seam=1.-smoothstep(.006,.021,min(UV.y,1.-UV.y));
	float luff=1.-smoothstep(.027,.054,UV.x);
	float trim=1.-smoothstep(.009,.016,abs(UV.y-.10));
	trim=max(trim,1.-smoothstep(.009,.016,abs(UV.y-.90)));
	wool=mix(wool,vec3(.72,.40,.14),trim*.74);
	wool*=1.-.24*seam-.18*luff;
	float x=UV.x-.47;
	float peak=.59-.69*(.38-abs(x));
	float ridge=(1.-smoothstep(.007,.014,abs(UV.y-peak)))*(1.-smoothstep(.22,.24,abs(x)));
	wool=mix(wool,vec3(.90,.59,.25),ridge*.77);
	ALBEDO=wool*(.94+.07*fleck+.025*weave);
	ROUGHNESS=.95;
	SPECULAR=.17;
	BACKLIGHT=vec3(.12,.036,.017);
}
"""
	var cloth := ShaderMaterial.new()
	cloth.shader = sh
	return cloth

func _sky_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/title_alpine_sky.gdshader")
	material.set_shader_parameter("far_photo",load("res://assets/scenery/west_alpine_parallax/MountDeborah.webp"))
	material.set_shader_parameter("near_photo",load("res://assets/scenery/glacier_parallax/FarTitlis.webp"))
	return material
