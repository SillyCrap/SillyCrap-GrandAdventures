extends CanvasLayer
## Live in-engine attract clips. Native resolution, authentic rigs, any input returns to the menu.
## Chosen over pre-rendered video so the reel stays sharp on high-DPI screens and small in the package.

signal finished

const Stage := preload("res://scripts/story/cinematic_stage.gd")
const Overlay := preload("res://scripts/story/cinematic_overlay.gd")
const Voice := preload("res://scripts/story/cinematic_voice.gd")
const Lines := preload("res://scripts/story/cinematic_lines.gd")
const MAYOR := preload("res://assets/models/folk/mayor_chuanshan.glb")
const DOLPHIN := preload("res://assets/models/sky/dolphin_seraphic.glb")
const BERRY := preload("res://assets/models/props/jui_berry.glb")

var clip_index := 0
var _viewport: SubViewport
var _stage: Node3D
var _overlay: CanvasLayer
var _voice: Node
var _time := 0.0
var _clip := ""
var _mayor: Node3D
var _dolphin: Node3D
var _berry: Node3D
var _power_i := 0
var _done := false

const CLIPS := ["toll", "jui", "stomp", "climb", "blizzard", "camp"]
const POWERS := ["honey", "gloves", "giant", "spicy"]

func play(start_clip := 0) -> void:
	layer = 100
	clip_index = posmod(start_clip, CLIPS.size())
	_build()
	_start_clip(CLIPS[clip_index])

func _build() -> void:
	var holder := SubViewportContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.stretch = false
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_4X if not OS.has_feature("android") else Viewport.MSAA_2X
	holder.add_child(_viewport)
	_stage = Stage.new()
	_viewport.add_child(_stage)
	_stage.build(1 if OS.has_feature("android") else 2)
	_overlay = Overlay.new()
	add_child(_overlay)
	_overlay.setup()
	_overlay.skip.text = "Any button to return"
	_voice = Voice.new()
	add_child(_voice)
	_fit()
	get_viewport().size_changed.connect(_fit)
	_overlay.set_letterbox(1.0)
	_overlay.fade.modulate.a = 1.0

func _fit() -> void:
	var screen := get_viewport().get_visible_rect().size
	_viewport.size = Vector2i(maxi(64, int(screen.x)), maxi(64, int(screen.y)))

func _start_clip(name: String) -> void:
	_clip = name
	_time = 0.0
	_stage.hold_actors = name == "stomp"
	_clear_props()
	match name:
		"toll":
			_stage.set_mood("summit")
			_stage.place_heroes(Vector3(-0.8, 0, 1.6), Vector3(0.7, 0, 1.8), Vector3(0, 0, -1))
			_stage.play(_stage.stiffles, &"idle")
			_stage.play(_stage.larry, &"idle")
			_spawn_dolphin()
			_speak("dolphin", "A flying dolphin waited at the dock. The fare, painted in gold, was not a suggestion.")
		"jui":
			_stage.set_mood("sunrise")
			_stage.place_heroes(Vector3(-0.3, 0, 1.6), Vector3(1.2, 0, 1.8))
			_stage.play(_stage.stiffles, &"eat")
			_spawn_berry()
			_power_i = 0
			_speak("badjui", Lines.text_for("badjui"))
		"stomp":
			_stage.set_mood("sunrise")
			_stage.place_heroes(Vector3(0.0, 0, 1.4), Vector3(0.05, 0, 1.45))
			_stage.play(_stage.stiffles, &"dizzy")
			_stage.play(_stage.larry, &"hop")
			_speak("cine_attract_stomp", Lines.text_for("cine_attract_stomp"))
		"climb":
			_stage.set_mood("summit")
			_stage.place_heroes(Vector3(-0.5, 0, -1.0), Vector3(1.0, 0, -1.6))
			_stage.play(_stage.stiffles, &"walk")
			_stage.play(_stage.larry, &"walk")
			_speak("terrace", Lines.text_for("terrace"))
		"blizzard":
			_stage.set_mood("blizzard")
			_stage.place_heroes(Vector3(-0.4, 0, 0.4), Vector3(1.0, 0, 0.2))
			_stage.play(_stage.stiffles, &"brace")
			_stage.play(_stage.larry, &"brace")
			_speak("storm1", Lines.text_for("storm1"))
		"camp":
			_stage.set_mood("camp")
			_stage.place_heroes(Vector3(-5.4, 0, 7.2), Vector3(-7.2, 0, 7.4))
			_stage.play(_stage.stiffles, &"sit")
			_stage.play(_stage.larry, &"sit")
			_speak("fire1", Lines.text_for("fire1"))

func _speak(beat: String, fallback: String) -> void:
	var text := Lines.text_for(beat)
	if text.is_empty():
		text = fallback
	_overlay.show_line("Narrator", text)
	_voice.speak(beat, 3.0)

func _spawn_dolphin() -> void:
	_dolphin = DOLPHIN.instantiate() as Node3D
	_stage.add_child(_dolphin)
	_fit_model(_dolphin, 3.4)
	_dolphin.position = Vector3(0.1, _stage.ground_height(0.1, 0.2) + 0.4, 0.2)
	_dolphin.rotation_degrees = Vector3(0, 180, 0)
	var anim := _dolphin.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(&"fly"):
		anim.play(&"fly")
	var sign := Label3D.new()
	sign.text = "RIDE FOR 6 GOLD?"
	sign.font_size = 64
	sign.modulate = Color("#f2d291")
	sign.outline_size = 10
	sign.position = Vector3(0.2, _dolphin.position.y + 2.4, -0.2)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_stage.add_child(sign)
	sign.name = "FareSign"

func _spawn_mayor() -> void:
	_mayor = MAYOR.instantiate() as Node3D
	_stage.add_child(_mayor)
	_fit_model(_mayor, 1.7)
	_mayor.position = Vector3(2.6, _stage.ground_height(2.6, 0.6), 0.6)
	_mayor.look_at(Vector3(_stage.stiffles.position.x, _mayor.position.y, _stage.stiffles.position.z))
	var anim := _mayor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(&"idle"):
		anim.play(&"idle")

func _spawn_berry() -> void:
	_berry = BERRY.instantiate() as Node3D
	_stage.add_child(_berry)
	_fit_model(_berry, 0.35)
	_berry.position = Vector3(0.15, _stage.ground_height(0.15, 1.1) + 1.15, 1.1)

func _fit_model(model: Node3D, height: float) -> void:
	var bounds := AABB()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box: AABB = mesh.transform * mesh.get_aabb()
		bounds = box if not bounds.has_volume() else bounds.merge(box)
	if bounds.size.y > 0.01:
		model.scale *= height / bounds.size.y

func _clear_props() -> void:
	for node in [_mayor, _dolphin, _berry]:
		if is_instance_valid(node):
			node.queue_free()
	_mayor = null
	_dolphin = null
	_berry = null
	var sign := _stage.get_node_or_null("FareSign")
	if sign:
		sign.queue_free()
	_stage.stiffles.scale = Vector3.ONE
	_stage.larry.scale = Vector3.ONE

func _process(dt: float) -> void:
	if _done:
		return
	_time += dt
	_overlay.fade.modulate.a = maxf(0.0, _overlay.fade.modulate.a - dt * 1.2)
	_camera(dt)
	match _clip:
		"toll":
			_toll(dt)
		"jui":
			_jui(dt)
		"stomp":
			var hop := absf(sin(_time * 7.0))
			var ground: float = _stage.ground_height(0.0, 1.4)
			_stage.stiffles.position = Vector3(0.0, ground, 1.4)
			_stage.larry.position = Vector3(0.05, ground + 1.15 + hop * 0.85, 1.45)
			_stage.stiffles.scale = Vector3(1.0 + (1.0 - hop) * 0.18, 1.0 - (1.0 - hop) * 0.28, 1.0 + (1.0 - hop) * 0.18)
			if _time > 6.2:
				_stage.larry.position = _stage.stiffles.position + Vector3(1.3, 0, 0.2)
				_stage.stiffles.scale = Vector3.ONE
				_stage.play(_stage.larry, &"idle")
		"climb":
			_stage.stiffles.position.z -= dt * 0.55
			_stage.larry.position.z -= dt * 0.7
	if _time >= _clip_length():
		clip_index = (clip_index + 1) % CLIPS.size()
		_overlay.fade.modulate.a = 1.0
		_start_clip(CLIPS[clip_index])

func _clip_length() -> float:
	return 11.5 if _clip == "toll" else (12.0 if _clip == "jui" else (8.0 if _clip == "stomp" else 7.5))

func _toll(_dt: float) -> void:
	if _time > 2.4 and _mayor == null:
		_spawn_mayor()
		_speak("cine_attract_toll", "Stiffles had not paid. Mayor Chuanshan had noticed. The dolphin, wisely, stayed out of it.")
	if _mayor and _time > 4.2 and _time < 4.4:
		var anim := _mayor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim and anim.has_animation(&"staff_swing"):
			anim.play(&"staff_swing")
		_stage.play(_stage.stiffles, &"startled")
	if _time > 5.0:
		_stage.stiffles.position.z += _dt * 1.8
		_stage.stiffles.position.y += sin(_time * 8.0) * 0.02
	if _dolphin:
		_dolphin.position.y = _stage.ground_height(0.1, 0.2) + 0.4 + sin(_time * 1.6) * 0.12
		_dolphin.rotation_degrees.z = sin(_time * 7.0) * (4.0 if _time > 4.6 else 1.2)

func _jui(_dt: float) -> void:
	var slot := int(_time / 2.6)
	if slot != _power_i and slot < POWERS.size():
		_power_i = slot
		_apply_power(POWERS[_power_i])
	if _berry:
		_berry.rotate_y(_dt * 1.4)
		_berry.visible = fmod(_time, 2.6) < 1.1

func _apply_power(kind: String) -> void:
	_stage.stiffles.scale = Vector3.ONE
	match kind:
		"honey":
			_stage.play(_stage.stiffles, &"run")
			_speak("power_honey", Lines.text_for("power_honey"))
		"gloves":
			_stage.play(_stage.stiffles, &"box")
			_speak("power_gloves", Lines.text_for("power_gloves"))
		"giant":
			_stage.stiffles.scale = Vector3.ONE * 1.85
			_stage.play(_stage.stiffles, &"happy")
			_speak("power_giant", Lines.text_for("power_giant"))
		"spicy":
			_stage.play(_stage.stiffles, &"sneeze")
			_speak("cine_attract_spicy", "Spicy Jui Jui. Watery eyes, steam from the ears, and one seed with somewhere to be.")

func _camera(_dt: float) -> void:
	var cam: Camera3D = _stage.camera
	match _clip:
		"toll":
			var push := clampf(_time / 3.0, 0.0, 1.0)
			var focus: Vector3 = _stage.stiffles.global_position + Vector3(0.2, 1.3, -0.4)
			cam.global_position = focus + Vector3(4.2, 1.8, 5.6).lerp(Vector3(3.2, 1.5, 4.4), push)
			cam.look_at(focus)
			cam.fov = lerpf(40.0, 34.0, push)
		"stomp":
			var punch := 1.0 if _time < 6.0 else 0.0
			cam.global_position = _stage.stiffles.global_position + Vector3(3.6, 2.8, 5.4)
			cam.look_at(_stage.stiffles.global_position + Vector3(0.0, 1.8, 0))
			cam.fov = 34.0
		"jui":
			cam.global_position = _stage.stiffles.global_position + Vector3(1.8, 1.7, 3.2)
			cam.look_at(_stage.stiffles.global_position + Vector3(0.2, 1.0, 0))
			cam.fov = 36.0
		"climb":
			cam.global_position = Vector3(-5.5, 5.2, 8.5)
			cam.look_at(Vector3(0, 3.4, -4))
			cam.fov = 44.0
		"blizzard":
			cam.global_position = Vector3(3.2, 3.6, 7.0)
			cam.look_at(Vector3(0, 2.6, 0))
		"camp":
			cam.global_position = Vector3(-3.6, 2.8, 10.4)
			cam.look_at(Vector3(-6.2, 2.2, 7.6))

func _input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventJoypadMotion and absf(event.axis_value) < 0.5:
		return
	if event is InputEventMouseMotion and event.relative.length() < 1.0:
		return
	var meaningful := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton \
		or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventJoypadMotion or event is InputEventMouseMotion
	if meaningful and (not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch) or event.is_pressed()):
		get_viewport().set_input_as_handled()
		_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	_voice.stop()
	finished.emit()
	queue_free()
