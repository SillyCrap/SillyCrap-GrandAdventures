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


const SPECIES_VOICE := preload("res://scripts/species_voices.gd")
var species_bank := ""
const LOCAL_LAYERS := preload("res://scripts/props/lantern_air.gd")
var ambient_line := false
var animal_dialogue := true             # human-like narrator/guide presentation explicitly opts out
var reaction: Sprite3D
var reaction_kind := ""
var reaction_started := -100.0
var reaction_until := -100.0
var last_call := -100.0
var _fit_by_camera := {}
var _view_motion := {}
const PULL_IN_SECONDS := .34
const PULL_OUT_SECONDS := .18
var _text_half_size := Vector2.ZERO
const FIT_HIDE_PAD := 1.0
const FIT_SHOW_PAD := 8.0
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
	_text_half_size = Vector2(label.width * label.pixel_size, h) * 0.5
	if not visible:
		_clear_view_motion()
	# Constant width and type size. Only the background height fits more lines.
	bubble.scale = Vector3(label.width * label.pixel_size + .22, (h + .14) / .8, 1)
	bubble.position = Vector3(0, label.position.y - 0.08 * bubble.scale.y, -0.01)
	visible = true
	_presentation()
	# Animal dialogue is a single natural species call, never rapid syllable
	# samples. No call is invented for a species without a suitable recording.
	syllables = 0
	var selected_emotion := emotion if emotion in REACTION_MARKS else infer_reaction(what)
	if animal_dialogue:
		# A new line must never inherit a different line's emotional mark.
		reaction_until = now
		_start_reaction(selected_emotion)
		_presentation()
	if animal_dialogue or whole:
		var st: AudioStream
		if animal_dialogue and not species_bank.is_empty():
			st = SPECIES_VOICE.choose(species_bank,SPECIES_VOICE.dialogue_group(selected_emotion),true)
		else:
			st = streams.pick_random() if not streams.is_empty() else stream
		if st and (not animal_dialogue or now - last_call >= CALL_COOLDOWN) and _near_local_view():
			voice.stream = st
			if animal_dialogue and not species_bank.is_empty():
				voice.volume_db = -5.0 # comfortable close dialogue; source RMS capped at -18 dBFS
				if AudioServer.get_bus_index("Voice") >= 0: voice.bus = "Voice"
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
		if not _view_motion.is_empty():_clear_view_motion()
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


## City-specific dialogue may override this access gate; camera layers
## below only select a private seat if the seat can already see that city.
func _speech_access_mask() -> int:
	return 0


## Use the camera actually rendering each gameplay viewport, including a
## temporary cutscene camera replacing the normal grouped camera. Do not
## allocate a helper viewport or let a remote/dormant render target count.
func _active_speech_cameras() -> Array[Camera3D]:
	var found: Array[Camera3D] = []
	if not is_inside_tree():
		return found
	for node in get_tree().get_nodes_in_group("player_cam"):
		if not node is Camera3D:
			continue
		var viewport: Viewport = node.get_viewport()
		if viewport is SubViewport and viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			continue
		var camera := viewport.get_camera_3d()
		if is_instance_valid(camera) and not found.has(camera):
			found.append(camera)
	if found.is_empty() and get_tree().get_nodes_in_group("player_cam").is_empty():
		var camera := get_viewport().get_camera_3d()
		if is_instance_valid(camera):
			found.append(camera)
	return found


## Native perspective/orthographic projection of the billboard's four
## camera-facing corners, with inherited scale and real viewport bounds.
## A center-in-frustum check alone would leave half a bubble on screen.
func _quad_inside(camera: Camera3D, center: Vector3, half: Vector2, bounds: Rect2) -> bool:
	var view := camera.get_camera_transform()
	var right := view.basis.x.normalized()
	var up := view.basis.y.normalized()
	for dx in [-1.0, 1.0]:
		for dy in [-1.0, 1.0]:
			var corner: Vector3 = center + right * (half.x * dx) + up * (half.y * dy)
			# Reject near/far clipping as well as projected edge clipping.
			var depth := -view.basis.z.normalized().dot(corner - view.origin)
			if depth <= camera.near or depth >= camera.far or camera.is_position_behind(corner):
				return false
			var pixel := camera.unproject_position(corner)
			if not pixel.is_finite() or not bounds.has_point(pixel):
				return false
	return true


func _fits_camera(camera: Camera3D) -> bool:
	var rect := camera.get_viewport().get_visible_rect()
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return false
	var id := camera.get_instance_id()
	var was_fit := bool(_fit_by_camera.get(id, false))
	# Fully visible text stays until a corner touches the 1px inner edge;
	# a hidden bubble needs a small recovery margin to avoid flicker.
	var pad := FIT_HIDE_PAD if was_fit else minf(FIT_SHOW_PAD, minf(rect.size.x, rect.size.y) * .04)
	var inside := rect.grow(-pad)
	var bg := bubble.global_transform.basis.get_scale().abs()
	var label_scale := label.global_transform.basis.get_scale().abs()
	var mesh_half := Vector2(bg.x, bg.y) * .5  # unit QuadMesh, scaled as authored in say()
	var text_half := _text_half_size
	# Native label AABB captures actual long unbroken lines when available,
	# while the cached font measurement is valid even in the first frame.
	var aabb := label.get_aabb()
	text_half.x = maxf(text_half.x, maxf(absf(aabb.position.x), absf(aabb.end.x)))
	text_half.y = maxf(text_half.y, maxf(absf(aabb.position.y), absf(aabb.end.y)))
	text_half *= Vector2(label_scale.x, label_scale.y)
	var fit := _quad_inside(camera, bubble.global_position, mesh_half, inside) and _quad_inside(camera, label.global_position, text_half, inside)
	_fit_by_camera[id] = fit
	return fit


## Transient draw nodes are private to one camera; settled speech returns
## to the original shared draw with the union of readable seat layers.
func _drop_pull(state: Dictionary) -> void:
	for key in ["pull_bg", "pull_text"]:
		var n = state.get(key)
		if is_instance_valid(n):
			n.hide()
			n.queue_free()
		state.erase(key)


func _clear_view_motion() -> void:
	for state in _view_motion.values():
		_drop_pull(state)
	_view_motion.clear()
	_fit_by_camera.clear()


func _pull_nodes(state: Dictionary) -> void:
	if is_instance_valid(state.get("pull_bg")):
		return
	var bg := bubble.duplicate() as MeshInstance3D
	var words := label.duplicate() as Label3D
	bg.name = "SpeechPullBackground"
	words.name = "SpeechPullText"
	bg.set_meta("speech_pull_visual", true)
	words.set_meta("speech_pull_visual", true)
	bg.material_override = (bubble.mesh as QuadMesh).material.duplicate()
	add_child(bg)
	add_child(words)
	state.pull_bg = bg
	state.pull_text = words


func _depth(camera: Camera3D, world: Vector3) -> float:
	var view := camera.get_camera_transform()
	return -view.basis.z.normalized().dot(world - view.origin)


func _screen_radius(camera: Camera3D, center: Vector2) -> Vector2:
	var half := bubble.global_transform.basis.get_scale().abs() * .5
	var basis := camera.get_camera_transform().basis
	var across := camera.unproject_position(bubble.global_position + basis.x.normalized() * half.x)
	var above := camera.unproject_position(bubble.global_position + basis.y.normalized() * half.y)
	return Vector2(maxf(12., absf(across.x-center.x)), maxf(12., absf(above.y-center.y)))


## Begin beyond the nearest viewport edge, not at a different player or a
## magic world coordinate. On exit use the last displayed position even
## when the look-away puts the actual character behind the lens.
func _offscreen_edge(rect: Rect2, center: Vector2, radius: Vector2) -> Vector2:
	var p := center.clamp(rect.position, rect.end)
	var d := [p.x-rect.position.x, rect.end.x-p.x, p.y-rect.position.y, rect.end.y-p.y]
	var side := d.find(d.min())
	match side:
		0: return Vector2(rect.position.x-radius.x-12., p.y)
		1: return Vector2(rect.end.x+radius.x+12., p.y)
		2: return Vector2(p.x, rect.position.y-radius.y-12.)
		_: return Vector2(p.x, rect.end.y+radius.y+12.)


func _draw_pull(camera: Camera3D, mask: int, state: Dictionary, screen: Vector2, alpha: float) -> void:
	_pull_nodes(state)
	var bg: MeshInstance3D = state.pull_bg
	var words: Label3D = state.pull_text
	var depth := clampf(float(state.depth), camera.near+.05, camera.far-.05)
	var world := camera.project_position(screen, depth)
	var offset := world-bubble.global_position
	# Keep the canonical authored text offset, scale, style and line wrapping.
	var bt := bubble.global_transform
	var lt := label.global_transform
	bt.origin += offset
	lt.origin += offset
	bg.global_transform = bt
	words.global_transform = lt
	bg.layers = mask
	words.layers = mask
	words.text = label.text
	words.width = label.width
	var color := label.modulate
	color.a *= alpha
	words.modulate = color
	var mat := bg.material_override as StandardMaterial3D
	mat.no_depth_test = (bubble.mesh as QuadMesh).material.no_depth_test
	mat.albedo_color = Color(1.,1.,1.,alpha)
	words.no_depth_test = label.no_depth_test
	bg.visible = alpha > .01
	words.visible = alpha > .01
	state.anchor = screen


func _camera_motion(camera: Camera3D, mask: int, state: Dictionary, fit: bool) -> bool:
	var phase: String = str(state.get("phase", "hidden"))
	var rect := camera.get_viewport().get_visible_rect()
	var center := camera.unproject_position(bubble.global_position) if fit else Vector2.ZERO
	if phase == "hidden":
		if not fit:return false
		state.phase = "in"
		state.since = clock
		state.depth = _depth(camera,bubble.global_position)
		state.radius = _screen_radius(camera,center)
		state.edge = _offscreen_edge(rect,center,state.radius)
		state.anchor = state.edge
		phase = "in"
	elif not fit and phase in ["in","steady"]:
		state.phase = "out"
		state.since = clock
		state.start = state.anchor
		state.edge = _offscreen_edge(rect,state.anchor,state.radius)
		phase = "out"
	if phase == "in":
		var t := clampf((clock-float(state.since))/PULL_IN_SECONDS,0.,1.)
		if t >= 1.:
			_drop_pull(state)
			state.phase = "steady"
			state.anchor = center
			return fit
		# Elastic ease, a slight over-travel and perpendicular damped wobble
		# on entry. The destination itself must be fully readable.
		var edge: Vector2 = state.edge
		var ease_out := 1.-pow(1.-t,3.)
		var progress := ease_out + sin(t*PI)*.055*t
		var across := (center-edge).normalized().orthogonal()
		var toward := edge.lerp(center,progress) + across*sin(t*TAU*1.5)*5.*(1.-t)
		if progress>1.:
			# Small elastic over-travel is constrained to the readable seat
			# interior. A bubble near the opposite edge cannot wobble out.
			var radius:Vector2=state.radius
			var safe_min:=rect.position+radius+Vector2.ONE
			var safe_max:=rect.end-radius-Vector2.ONE
			if safe_min.x<safe_max.x and safe_min.y<safe_max.y:
				toward=toward.clamp(safe_min,safe_max)
		state.depth = _depth(camera,bubble.global_position)
		state.radius = _screen_radius(camera,center)
		_draw_pull(camera,mask,state,toward,smoothstep(0.,.32,t))
		return false
	if phase == "out":
		var t := clampf((clock-float(state.since))/PULL_OUT_SECONDS,0.,1.)
		if t >= 1.:
			_drop_pull(state)
			state.phase = "hidden"
			return false
		var start:Vector2 = state.start
		var edge:Vector2 = state.edge
		# Pull quickly across the nearest edge, fading as it goes. A clipped
		# sliver cannot remain parked; it is recycled after at most .18 s.
		var progress := smoothstep(0.,1.,t)
		var along := (edge-start).normalized().orthogonal()
		_draw_pull(camera,mask,state,start.lerp(edge,progress)+along*sin(t*PI)*3.,1.-smoothstep(0.,1.,t))
		return false
	state.anchor = center
	state.depth = _depth(camera,bubble.global_position)
	state.radius = _screen_radius(camera,center)
	return fit


func _fitted_speech_layers(base_layers: int) -> int:
	var access := _speech_access_mask()
	var cameras := _active_speech_cameras()
	if cameras.is_empty():
		_clear_view_motion()
		# No camera in some isolated model/editor tests. Keep text data
		# unchanged; there is no viewport where a partial image can render.
		return (access if access != 0 else base_layers) if not is_inside_tree() or get_tree().get_nodes_in_group("player_cam").is_empty() else 0
	var admitted := 0
	var active_ids: Array[int] = []
	for camera in cameras:
		var id := camera.get_instance_id()
		active_ids.append(id)
		var private_mask := camera.cull_mask & LOCAL_LAYERS.PRIVATE_MASK
		# Main gives each seat exactly one reserved layer. An unsplit
		# editor/title camera may enable all layers; use its shared lane.
		if private_mask!=0 and (private_mask & (private_mask-1))!=0:private_mask=0
		var mask := private_mask if private_mask != 0 else (access if access != 0 else 1)
		# Never animate into an unauthorized secret-city camera, even on
		# the exit frame. This is an access gate, not a fit/visibility test.
		if (access != 0 and (camera.cull_mask & access) == 0) or (camera.cull_mask & mask) == 0:
			if _view_motion.has(id):_drop_pull(_view_motion[id])
			_view_motion.erase(id)
			_fit_by_camera.erase(id)
			continue
		var eligible := access != 0 or (base_layers & camera.cull_mask) != 0
		var fit := eligible and _fits_camera(camera)
		if not eligible:_fit_by_camera.erase(id)
		var state: Dictionary = _view_motion.get(id,{})
		if fit or not state.is_empty():
			if _camera_motion(camera,mask,state,fit):
				admitted |= mask
			_view_motion[id] = state
	for id in _view_motion.keys():
		if not active_ids.has(id):
			_drop_pull(_view_motion[id])
			_view_motion.erase(id)
	for id in _fit_by_camera.keys():
		if not active_ids.has(id):
			_fit_by_camera.erase(id)
	return admitted


func _presentation() -> void:
	var spatial := not peripheral or not peripheral_mode()
	var layers := _local_layers() if animal_dialogue or (ambient_line and spatial) else 1
	if not spatial and not _view_motion.is_empty():_clear_view_motion()
	var fitted := _fitted_speech_layers(layers) if spatial else 0
	bubble.layers = fitted
	label.layers = fitted
	bubble.visible = spatial and fitted != 0
	label.visible = spatial and fitted != 0
	if reaction:
		# Emotion marks and voice keep their existing nearby-seat policy.
		# Fitting a readable bubble is presentation only, not dialogue state.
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
