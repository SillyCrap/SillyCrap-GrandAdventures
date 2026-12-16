extends Control
class_name Reaction
## An anime reaction pop-up: when something happens to someone (knocked flying, honey snatched, the bear
## wakes...), a round, face-shaped bubble pops up in the corner of the view of whoever's watching, with a
## live close-up of THEIR FACE in it (a little camera right in front of them) over a soft burst of colour,
## a thick white rim and an ink outline, and an expression mark bouncing beside it: a big "!", a "?!",
## an anger vein, a sweat drop, sparkles, hearts. It boings in, wobbles, and shrinks away.
## Rationed (see Main.react): only now and then, never a flood.

const SIZE := Vector2(190, 190)
const SHADER := """
shader_type canvas_item;
uniform sampler2D face : filter_linear;
uniform vec4 col : source_color = vec4(0.9, 0.3, 0.3, 1.0);
uniform float t = 0.0;
void fragment() {
	vec2 p = UV - vec2(0.5);
	// a slightly squashed, wobbling circle: face-shaped
	float wob = 1.0 + sin(atan(p.y, p.x) * 3.0 + t * 6.0) * 0.012;
	float r = length(p * vec2(1.0, 1.06)) * wob;
	float ink = 1.0 - smoothstep(0.495, 0.5, r);
	float rim = 1.0 - smoothstep(0.462, 0.468, r);
	float inner = 1.0 - smoothstep(0.43, 0.436, r);
	vec3 glow = mix(vec3(1.0), col.rgb, smoothstep(0.0, 0.43, r));          // soft burst, light in the middle
	vec4 f = texture(face, UV);
	vec3 c = mix(glow, f.rgb, f.a);
	vec4 o = vec4(0.02, 0.01, 0.04, ink);
	o = mix(o, vec4(1.0), rim);
	o = mix(o, vec4(c, 1.0), inner);
	COLOR = o;
}
"""
## The word asked for, turned into a mark: [emote kind or text, colour].
const MARKS := {"OUCH!!": ["!!", Color(1.0, 0.9, 0.2)], "SWEET!!": ["hearts", null], "BOOM!": ["!", Color(1.0, 0.6, 0.1)],
	"SPLAT!": ["sweat", null], "MY HONEY?!": ["?!", Color(1.0, 0.85, 0.2)], "NOOO!": ["sweat", null],
	"RAAAH!!": ["anger", null], "...REALLY?!": ["anger", null], "!!": ["sparkle", null], "OOF!": ["dizzy", null]}

var face_cam: Camera3D
var vp: SubViewport
var subject: Node3D
var mat: ShaderMaterial
var mark: Control
var age := 0.0


## Pop one up over [view] (a player's SubViewportContainer), of [who]; [word] picks the mark.
static func show_on(view: Control, world: World3D, who: Node3D, word: String, col: Color, left := false) -> Reaction:
	var r := Reaction.new()
	r._build(view, world, who, word, col, left)
	return r


func _build(view: Control, world: World3D, who: Node3D, word: String, col: Color, left: bool) -> void:
	subject = who
	name = "Reaction"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	pivot_offset = SIZE * 0.5
	view.add_child(self)
	vp = SubViewport.new()                                                  # the face, live
	vp.world_3d = world
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(SIZE)
	add_child(vp)
	face_cam = Camera3D.new()
	face_cam.fov = 30.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 1.0); env.ambient_light_energy = 0.9
	face_cam.environment = env
	vp.add_child(face_cam)
	_aim()
	face_cam.current = true
	var bubble := ColorRect.new()
	bubble.size = SIZE
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new(); var sh := Shader.new(); sh.code = SHADER; mat.shader = sh
	mat.set_shader_parameter("col", col)
	mat.set_shader_parameter("face", vp.get_texture())
	bubble.material = mat
	add_child(bubble)
	# the expression mark, up by the top of the head
	var m: Array = MARKS.get(word, ["!", Color(1.0, 0.9, 0.2)])
	if m[1] == null:
		var tr := TextureRect.new()
		tr.texture = Anime.emote_texture(m[0])
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(80, 80)
		mark = tr
	else:
		var l := Label.new()
		l.text = m[0]
		l.add_theme_font_size_override("font_size", 72)
		l.add_theme_color_override("font_color", m[1])
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04))
		l.add_theme_constant_override("outline_size", 16)
		l.size = Vector2(90, 90)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark = l
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(SIZE.x - 62, -26) if not left else Vector2(-22, -26)
	mark.pivot_offset = Vector2(40, 40)
	mark.rotation = 0.25 if not left else -0.25
	add_child(mark)
	# boing in, wobble, shrink away
	var w := view.size
	position = Vector2(w.x - SIZE.x - 30.0, 34.0) if not left else Vector2(30.0, 34.0)
	scale = Vector2(0.05, 0.05)
	mark.scale = Vector2.ZERO
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(self, "scale", Vector2(1.12, 0.92), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(0.95, 1.05), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08)
	tw.parallel().tween_property(mark, "scale", Vector2(1.3, 1.3), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mark, "scale", Vector2.ONE, 0.08)
	tw.tween_interval(0.85)
	tw.tween_property(self, "scale", Vector2(0.0, 0.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


## The little camera sits right in front of their face, looking them in the eye.
func _aim() -> void:
	if subject == null or not is_instance_valid(subject) or not subject.is_inside_tree():
		return
	var h: float = subject.get("body_h") if subject.get("body_h") != null else (subject.get("height") if subject.get("height") != null else 1.0)
	var yaw := 0.0
	var mr = subject.get("model_root")
	if mr is Node3D:
		yaw = (mr as Node3D).global_rotation.y
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var head: Vector3 = subject.global_position + Vector3.UP * h * 0.76 + fwd * h * 0.16
	var dist := maxf(h * 1.15, 0.9)
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	face_cam.global_position = head + fwd * dist + Vector3.UP * h * 0.05 + right * dist * 0.15
	face_cam.far = dist + h * 1.2                                           # (nothing behind them: just the glow)
	face_cam.look_at(head, Vector3.UP)


func _process(dt: float) -> void:
	age += dt
	if mat:
		mat.set_shader_parameter("t", age)
	if mark:
		mark.rotation += sin(age * 14.0) * 0.012                           # the mark jiggles
	if face_cam:
		_aim()
