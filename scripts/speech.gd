extends Node3D
class_name Speech
## A speech bubble over a pet's head: pops up, sits there long enough to read, pops away. While it's up
## they babble (quick little syllables in their own voice, like a cartoon).

var label: Label3D
var bubble: MeshInstance3D
var voice: AudioStreamPlayer3D
var stream: AudioStream
var until := 0.0
var syllables := 0
var next_syl := 0.0
var pitch := 1.6
var text := ""
var clock := 0.0                    # game time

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
	label.font_size = 44
	label.pixel_size = 0.0055
	label.modulate = Color(0.12, 0.1, 0.14)
	label.outline_size = 0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = 420
	label.position.y = 0.06
	add_child(label)
	voice = AudioStreamPlayer3D.new()
	voice.unit_size = 6.0
	voice.max_db = 2.0
	add_child(voice)
	visible = false
	return self


## Say [what] (it stays up longer the more there is to read).
func say(what: String) -> void:
	text = what
	label.text = what
	var now := clock
	until = now + 1.6 + what.length() * 0.055
	var lines := ceili(what.length() / 22.0)
	var w := clampf(what.length() * 0.105, 0.9, 2.5)
	bubble.scale = Vector3(w + 0.35, 0.32 + lines * 0.27, 1)
	bubble.position.y = -0.02
	visible = true
	scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 1.12, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, 0.08)
	syllables = clampi(int(what.length() / 3.0), 2, 14)
	next_syl = now


func speaking() -> bool:
	return visible


func _process(dt: float) -> void:
	clock += dt
	if not visible:
		return
	var now := clock
	if syllables > 0 and now >= next_syl and stream:              # babble
		voice.stream = stream
		voice.pitch_scale = pitch * randf_range(0.85, 1.25)
		voice.play()
		syllables -= 1
		next_syl = now + randf_range(0.07, 0.12)
	if now > until:
		visible = false
