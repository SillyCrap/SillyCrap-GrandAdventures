extends Node3D
class_name Speech
## A speech bubble over a pet's head: pops up, sits there long enough to read, pops away. While it's up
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
var pop := 1.0                      # the pop-up bounce
var base_y := 0.0
var reach := 1.0                    # bigger far off and in small split screens, so it stays readable

const NEAR := 6.0                   # closer than this, the bubble is its own size
const MOST := 3.2                   # (never more than this many times bigger)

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
	base_y = position.y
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
	label.pixel_size = 0.0042
	label.modulate = Color(0.12, 0.1, 0.14)
	label.outline_size = 0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = 380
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
func say(what: String) -> void:
	line_started.emit(what)
	revision += 1
	text = what
	label.text = what
	var now := clock
	until = now + (1.6 + what.length() * 0.055) / sqrt(pace)
	# fit the bubble round the words (measured with the font: wrapped at the label's width)
	var font := label.font if label.font else ThemeDB.fallback_font
	var px := font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
	var lines := maxi(1, ceili(px / float(label.width)))
	var w := minf(px, label.width) * label.pixel_size
	var h := lines * font.get_height(label.font_size) * label.pixel_size
	bubble.scale = Vector3(w + 0.3, (h + 0.2) / 0.8, 1)          # (the texture's bottom fifth is the tail)
	bubble.position = Vector3(0, label.position.y - 0.08 * bubble.scale.y, -0.01)
	visible = true
	_presentation()
	if bubble.visible:
		pop = 0.2
		_size_up()
		var tw := create_tween()
		tw.tween_property(self, "pop", 1.12, 0.12 / pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "pop", 1.0, 0.08 / pace)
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
	if bubble.visible:
		_size_up()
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
	bubble.visible = spatial
	label.visible = spatial
	if not spatial:
		scale = Vector3.ONE
		position.y = base_y


## How big to be: as seen by the nearest player's camera, far away or in a small split screen it grows
## (so a line stays readable), up close it's its own size.
func _size_up() -> void:
	reach = 1.0
	if is_inside_tree():
		var best := INF
		for c in get_tree().get_nodes_in_group("player_cam"):
			var cam := c as Camera3D
			if cam == null or not cam.is_inside_tree():
				continue
			var d := cam.global_position.distance_to(global_position)
			var vh := float(cam.get_viewport().get_visible_rect().size.y)
			var small := clampf(720.0 / maxf(vh, 1.0), 1.0, 2.0)               # a quarter screen: twice the size
			var k := maxf(1.0, d / NEAR) * small
			if d < best:
				best = d
				reach = minf(k, MOST)
	scale = Vector3.ONE * pop * reach
	position.y = base_y + (reach - 1.0) * 0.25


func _voice_started(clip: AudioStream, single: bool) -> void:
	var length := clip.get_length() / maxf(voice.pitch_scale, 0.1)
	if length > 0.0:
		voice_beat.emit(length, single)
