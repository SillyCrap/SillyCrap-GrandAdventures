extends Node3D
class_name Speech
## A speech bubble over a pet's head: appears at a fixed size and stays long enough to read. While it's up
## they babble (quick little syllables in their own voice, like a cartoon).

signal line_started(line: String)
signal voice_beat(seconds: float, whole_line: bool)

var label: Label3D
var bubble: MeshInstance3D
var voice: AudioStreamPlayer3D
var stream: AudioStream
var until := 0.0
var syllables := 0
var next_syl := 0.0
var pitch := 1.6
var text := ""
var revision := 0
var peripheral := false               # player banter only; NPC interest/dialogue stays spatial
var whole := false                  # play the voice once per line (a real animal call), not babble
var streams: Array = []             # (whole) a few different calls to pick from, line to line
var pace := 1.0                     # how they talk: Larry 1.4 (quick: pops up fast, gone fast), Stiffles 0.7 (slooow)
var clock := 0.0                    # game time


const LOCAL_LAYERS := preload("res://scripts/props/lantern_air.gd")
var ambient_line := false

static var _tex: Texture2D


static func bubble_texture() -> Texture2D:
	if _tex == null:
		var w := 128; var h := 72
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var inside := false
				var r := 18.0
				var bx := clampf(x, r, w - r); var by := clampf(y, r, h - 14 - r)
				if y < h - 14 and Vector2(x, y).distance_to(Vector2(bx, by)) <= r:
					inside = true
				if y >= h - 16 and y < h and absf(x - 40 + (y - (h - 16)) * 0.9) < (h - y) * 0.6:   # the tail
					inside = true
				img.set_pixel(x, y, Color(1, 1, 1, 0.94) if inside else Color(1, 1, 1, 0))
		_tex = ImageTexture.create_from_image(img)
	return _tex


func setup(height: float, voice_stream: AudioStream, voice_pitch: float) -> Speech:
	position.y = height + 0.45
	stream = voice_stream
	pitch = voice_pitch
	bubble = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = bubble_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true                                # (or it ignores the size we give it)
	mat.no_depth_test = true
	mat.render_priority = 10
	q.material = mat
	bubble.mesh = q
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bubble)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 11
	label.font_size = 32
	label.pixel_size = 0.0039
	label.modulate = Color(0.12, 0.1, 0.14)
	label.outline_size = 0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = 324
	label.position.y = 0.06
	add_child(label)
	voice = AudioStreamPlayer3D.new()
	voice.unit_size = 3.5
	voice.max_db = 0.0
	voice.max_distance = 26.0
	add_child(voice)
	visible = false
	return self


## Say [what] (it stays up longer the more there is to read).
func say(what: String, ambient := false) -> void:
	ambient_line = ambient
	# Explicit interaction lines may sit in front of an NPC; idle dialogue
	# should not shine through distant rock.
	(bubble.mesh as QuadMesh).material.no_depth_test = not ambient
	label.no_depth_test = not ambient
	line_started.emit(what)
	revision += 1
	text = what
	label.text = what
	var now := clock
	until = now + (1.6 + what.length() * 0.055) / sqrt(pace)
	var font := label.font if label.font else ThemeDB.fallback_font
	var h := font.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_CENTER, label.width, label.font_size).y * label.pixel_size
	# Constant width and type size. Only the background height fits more lines.
	bubble.scale = Vector3(label.width * label.pixel_size + .22, (h + .14) / .8, 1)
	bubble.position = Vector3(0, label.position.y - 0.08 * bubble.scale.y, -0.01)
	visible = true
	_presentation()
	syllables = clampi(int(what.length() / 3.0), 2, 14)
	next_syl = now
	if whole:
		syllables = 0
		var st: AudioStream = streams.pick_random() if not streams.is_empty() else stream
		if st:
			voice.stream = st
			voice.pitch_scale = pitch * randf_range(0.93, 1.07) * lerpf(1.0, pace, 0.35)   # a quicker / lazier call
			voice.play()
			_voice_started(st, true)


func speaking() -> bool:
	return visible


func _process(dt: float) -> void:
	clock += dt
	if not visible:
		return
	_presentation()
	var now := clock
	if syllables > 0 and now >= next_syl and stream:              # babble
		voice.stream = stream
		voice.pitch_scale = pitch * randf_range(0.85, 1.25)
		voice.play()
		_voice_started(stream, false)
		syllables -= 1
		next_syl = now + randf_range(0.07, 0.12)
	if now > until:
		visible = false


static func peripheral_mode() -> bool:
	return OS.has_feature("mobile") or TouchControls.active


func _presentation() -> void:
	var spatial := not peripheral or not peripheral_mode()
	var layers := 1
	if ambient_line and spatial:
		layers = 0
		for node in get_tree().get_nodes_in_group("player_cam"):
			var camera := node as Camera3D
			if camera and camera.global_position.distance_squared_to(global_position) <= 324.0:
				layers |= camera.cull_mask & LOCAL_LAYERS.PRIVATE_MASK
	bubble.layers = layers
	label.layers = layers
	bubble.visible = spatial and layers != 0
	label.visible = spatial and layers != 0


## Ambient chatter has one shared budget for the scene. Dialogue triggered
## by the player or a quest uses say() directly and is never blocked here.
func reserve_ambient() -> bool:
	if visible or not is_inside_tree():
		return false
	var scene := get_tree().current_scene
	var scope: Node = scene if scene else get_tree().root
	var now := Time.get_ticks_msec()
	if now < int(scope.get_meta(&"speech_ambient_until", 0)):
		return false
	for node in get_tree().get_nodes_in_group("player_cam"):
		var camera := node as Camera3D
		if camera and camera.global_position.distance_squared_to(global_position) <= 324.0:
			scope.set_meta(&"speech_ambient_until", now + 12000)
			return true
	return false


func _voice_started(clip: AudioStream, single: bool) -> void:
	var length := clip.get_length() / maxf(voice.pitch_scale, 0.1)
	if length > 0.0:
		voice_beat.emit(length, single)
