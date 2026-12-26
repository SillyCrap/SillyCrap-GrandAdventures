extends Node3D
class_name Speech
## A speech bubble over a pet's head: appears at a fixed size and stays long enough to read. While it's up
## they make their own animal call; the translated text remains readable. Anime marks punctuate emotional beats.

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
var animal_dialogue := true             # human-like narrator/guide presentation explicitly opts out
var reaction: Sprite3D
var reaction_kind := ""
var reaction_started := -100.0
var reaction_until := -100.0
var last_call := -100.0
const REACTION_MARKS := ["sweat", "anger", "sparkle", "shock", "hearts", "zzz", "dizzy"]
const CALL_COOLDOWN := 1.15
const REACTION_COOLDOWN := 1.3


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
	animal_dialogue = get_script().resource_path != "res://scripts/narrator_daughter_speech.gd"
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
func say(what: String, ambient := false, emotion := "") -> void:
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
	# Animal dialogue is a single natural species call, never rapid syllable
	# samples. No call is invented for a species without a suitable recording.
	syllables = 0
	if animal_dialogue:
		# A new line must never inherit a different line's emotional mark.
		reaction_until = now
		_start_reaction(emotion if emotion in REACTION_MARKS else infer_reaction(what))
		_presentation()
	if animal_dialogue or whole:
		var st: AudioStream = streams.pick_random() if not streams.is_empty() else stream
		if st and (not animal_dialogue or now - last_call >= CALL_COOLDOWN) and _near_local_view():
			voice.stream = st
			voice.pitch_scale = pitch * randf_range(0.93, 1.07) * lerpf(1.0, pace, 0.35)
			voice.play()
			last_call = now
			_voice_started(st, true)
	else:
		# Legacy non-animal callers are untouched.
		syllables = clampi(int(what.length() / 3.0), 2, 14)
		next_syl = now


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
	if reaction and reaction.visible:
		var elapsed := now - reaction_started
		reaction.scale = Vector3.ONE * (0.72 + 0.28 * clampf(elapsed / 0.14, 0.0, 1.0))
		reaction.modulate.a = clampf((reaction_until - now) / 0.22, 0.0, 1.0)
	if now > until:
		visible = false


static func peripheral_mode() -> bool:
	return OS.has_feature("mobile") or TouchControls.active


func _near_local_view() -> bool:
	return not animal_dialogue or _local_layers() != 0


func _local_layers() -> int:
	if not is_inside_tree():
		return 1
	var cameras := get_tree().get_nodes_in_group("player_cam")
	if cameras.is_empty():
		return 1
	var layers := 0
	for node in cameras:
		var camera := node as Camera3D
		if camera and camera.global_position.distance_squared_to(global_position) <= 324.0:
			layers |= camera.cull_mask & LOCAL_LAYERS.PRIVATE_MASK
			if (camera.cull_mask & LOCAL_LAYERS.PRIVATE_MASK) == 0:
				layers |= 1 # unsplit/editor camera without private layers
	return layers


func _presentation() -> void:
	var spatial := not peripheral or not peripheral_mode()
	var layers := _local_layers() if animal_dialogue or (ambient_line and spatial) else 1
	bubble.layers = layers
	label.layers = layers
	bubble.visible = spatial and layers != 0
	label.visible = spatial and layers != 0
	if reaction:
		reaction.layers = layers
		reaction.visible = layers != 0 and clock < reaction_until


## Explicit authored emotion is preferred; this restrained fallback covers
## existing dialogue without rewriting every speaker's lines. Neutral lines
## stay neutral. Use whole words rather than substring guesses ("love"/"glove").
static func infer_reaction(line: String) -> String:
	var words := line.to_lower()
	for ch in [".", ",", "!", "?", ":", ";", "*", "\n", "(", ")", "—", "-"]:
		words = words.replace(ch, " ")
	words = " " + words + " "
	for rule in [
		["anger", ["angry", "furious", "thief", "stolen", "quit it", "get off", "not the face"]],
		["sweat", ["sorry", "worried", "scared", "nervous", "please", "uh oh", "oh no"]],
		["hearts", ["love", "adorable", "darling", "sweetheart"]],
		["dizzy", ["dizzy", "woozy", "gag", "spleen"]],
		["zzz", ["sleepy", "nap", "yawn", "tired"]],
		["sparkle", ["thank you", "wonderful", "brilliant", "found it", "amazing", "hooray"]],
		["shock", ["what", "whoa", "wheeee", "ow", "help", "hot", "aah"]]
	]:
		for phrase in rule[1]:
			if words.contains(" " + phrase + " "):
				return rule[0]
	return ""


func _start_reaction(kind: String) -> void:
	if kind.is_empty() or clock - reaction_started < REACTION_COOLDOWN:
		return
	if not reaction:
		reaction = Sprite3D.new()
		reaction.name = "DialogueEmotion"
		reaction.pixel_size = 0.0075
		reaction.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		reaction.render_priority = 12
		reaction.shaded = false
		add_child(reaction)
	reaction_kind = kind
	reaction.texture = Anime.emote_texture(kind)
	reaction.position = Vector3(bubble.scale.x * 0.5 + 0.15, bubble.scale.y * 0.32 + 0.1, 0)
	reaction.no_depth_test = not ambient_line
	reaction_started = clock
	reaction_until = clock + 1.35
	reaction.modulate.a = 1.0
	reaction.scale = Vector3.ONE * 0.72
	_presentation()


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
