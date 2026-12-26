extends RefCounted
class_name Anime
## The anime look: cel-shaded characters with ink outlines, and the little cartoon marks that pop up over
## heads (sweat drops, anger veins, sparkles, "!", hearts, Zzz). Screen effects (speed lines, impact frames)
## live with each player's view in main.gd.

const OUTLINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;
uniform float width = 0.008;
uniform vec4 ink : source_color = vec4(0.08, 0.05, 0.1, 1.0);
void vertex() {
	// push each vertex out along its normal, scaled so the line stays about the same width on screen
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	VERTEX += NORMAL * width * clamp(clip.w * 0.18, 0.6, 3.0);
}
void fragment() {
	ALBEDO = ink.rgb;
}
"""

static var _outline: ShaderMaterial
static var _tex := {}


static func outline_material() -> ShaderMaterial:
	if _outline == null:
		var sh := Shader.new(); sh.code = OUTLINE_SHADER
		_outline = ShaderMaterial.new(); _outline.shader = sh
		_outline.render_priority = -1
	return _outline


## Cel shading and an ink outline for every mesh under [n]. The materials are shared (once per model),
## so each kind of character is only converted once.
## Black ink outlines round everything: off, to match the poster (no ink lines, just paint).
const OUTLINES := false

static func toonify(n: Node, width := 0.008) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is BaseMaterial3D and not m.has_meta("toon"):
				var b := m as BaseMaterial3D
				b.set_meta("toon", true)
				b.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				b.specular_mode = BaseMaterial3D.SPECULAR_TOON
				b.rim_enabled = true
				b.rim = 0.35
				b.rim_tint = 0.6
				if OUTLINES and b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:   # (off: the poster's painted look has none)
					var o: ShaderMaterial = outline_material().duplicate() if width != 0.008 else outline_material()
					if width != 0.008:
						o.set_shader_parameter("width", width)
					b.next_pass = o
	for c in n.get_children():
		toonify(c, width)


# ------------------------------------------------------------------ emotes over heads

## Pop a cartoon mark over [who] (anything with a height or body_h): "sweat", "anger", "sparkle", "shock",
## "hearts", "zzz". It bounces in, wobbles, and fades.
static func emote(who: Node3D, kind: String, secs := 1.4) -> Sprite3D:
	if who == null or not who.is_inside_tree():
		return null
	var h: float = who.get("height") if who.get("height") != null else (who.get("body_h") if who.get("body_h") != null else 1.0)
	var s := Sprite3D.new()
	s.texture = emote_texture(kind)
	s.pixel_size = 0.0075
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = 8
	s.shaded = false
	var side: float = {"dizzy": 0.0, "sweat": 0.35, "anger": 0.3, "cop_tsk": 0.67, "sparkle": 0.0, "shock": 0.0, "hearts": 0.0, "zzz": 0.3}.get(kind, 0.0)
	s.position = Vector3(side * h, h * 1.05 + 0.25, 0)
	s.set_meta("emote", kind)
	who.add_child(s)
	s.scale = Vector3.ONE * 0.2
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector3.ONE, 0.08)
	if kind == "sweat":
		tw.tween_property(s, "position:y", s.position.y - 0.25, secs * 0.8)
	elif kind == "dizzy":
		tw.tween_property(s, "rotation:z", TAU * 2.0, secs * 0.7)
	elif kind == "zzz":
		tw.tween_property(s, "position", s.position + Vector3(0.2, 0.4, 0), secs * 0.8)
	else:
		tw.tween_interval(secs * 0.7)
	tw.tween_property(s, "modulate:a", 0.0, secs * 0.2)
	tw.tween_callback(s.queue_free)
	return s


static func emote_texture(kind: String) -> Texture2D:
	if _tex.has(kind):
		return _tex[kind]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ink := Color(0.08, 0.05, 0.1)
	for y in n:
		for x in n:
			var p := Vector2(x - 31.5, y - 31.5)
			var c := Color(0, 0, 0, 0)
			match kind:
				"sweat":                                            # a fat blue drop with an outline and a shine
					var q := Vector2(p.x, p.y - 6.0)
					var inside := q.length() < 15.0 or (p.y < -6.0 and absf(p.x) < (p.y + 30.0) * 0.6)
					var rim := q.length() < 18.0 or (p.y < -6.0 and absf(p.x) < (p.y + 33.0) * 0.6 + 1.5)
					if rim: c = ink
					if inside: c = Color(0.55, 0.8, 1.0)
					if Vector2(p.x + 5, p.y - 1).length() < 4.0: c = Color(1, 1, 1)
				"anger":                                            # the red cross-vein
					for k in 4:
						var a := k * PI * 0.5 + PI * 0.25
						var d := Vector2(cos(a), sin(a))
						var along := p.dot(d); var across := absf(p.dot(Vector2(-d.y, d.x)))
						if along > 6.0 and along < 26.0 and across < 5.0 - (along - 6.0) * 0.12:
							c = Color(0.95, 0.15, 0.15)
				"cop_tsk":                                           # wordless disapproving little cartoon officer
					var bubble := Vector2(p.x,p.y+1.)
					if bubble.length()<29.5: c=ink
					if bubble.length()<27.5: c=Color("#fff1d0")
					if p.y>21. and p.y<31. and absf(p.x+12.+(p.y-22.)*.6)<(31.-p.y)*.8:c=ink
					var face := Vector2(p.x,p.y-3.)
					if face.length()<20.3:c=ink
					if face.length()<18.8:c=Color("#e4bd8a")
					# Peaked navy cap, gold badge, scowled eyelids and tsk mouth.
					if p.y>=-25. and p.y<=-11. and absf(p.x)<18.-absf(p.y+17.)*.40:c=Color("#284566")
					if p.y>=-14. and p.y<=-9. and absf(p.x)<21.:c=ink
					if absf(p.x)<3.2 and absf(p.y+20.)<3.5:c=Color("#e2b65e")
					for side:float in [-1.,1.]:
						var q:=Vector2(p.x-side*8.,p.y+1.)
						if q.length()<5.2:c=Color("#fff5e6")
						if absf(q.x)<2.1 and absf(q.y)<3.2:c=ink
						if absf(q.x)<6.1 and absf(q.y+3.+side*q.x*.5)<1.4:c=ink
					if absf(p.x)<3.2 and absf(p.y-12.+absf(p.x)*.24)<1.1:c=ink
					if Vector2(p.x-15.,p.y-8.).length()<3. or Vector2(p.x-21.,p.y-4.).length()<2.:c=Color("#b86d50")
				"sparkle":                                          # a four-point star
					var a2 := absf(p.x) * absf(p.y)
					if a2 < 22.0 and p.length() < 30.0 or p.length() < 5.0:
						c = Color(1.0, 0.95, 0.5)
				"shock":                                            # a big "!"
					if absf(p.x) < 6.0 - (p.y + 26.0) * 0.06 and p.y > -28.0 and p.y < 8.0 or Vector2(p.x, p.y - 20.0).length() < 6.5:
						c = Color(1.0, 0.25, 0.2)
					elif absf(p.x) < 9.0 - (p.y + 26.0) * 0.06 and p.y > -31.0 and p.y < 11.0 or Vector2(p.x, p.y - 20.0).length() < 9.5:
						c = ink
				"hearts":
					var u := p.x / 22.0; var v := -(p.y + 2.0) / 22.0
					var f := pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v
					if f <= 0.0: c = Color(1.0, 0.35, 0.55)
				"dizzy":                                            # stars going round
					for k2 in 3:
						var a3 := k2 * TAU / 3.0
						var c2 := Vector2(cos(a3), sin(a3) * 0.5) * 18.0
						var q2 := p - c2
						if absf(q2.x) * absf(q2.y) < 9.0 and q2.length() < 9.0 or q2.length() < 2.5:
							c = Color(1.0, 0.9, 0.3)
				"zzz":                                              # a Z
					if (p.y < -16 and p.y > -24 and absf(p.x) < 16) or (p.y > 16 and p.y < 24 and absf(p.x) < 16) \
							or (absf(p.y + p.x) < 6 and absf(p.x) < 16):
						c = Color(0.85, 0.9, 1.0)
			img.set_pixel(x, y, c)
	_tex[kind] = ImageTexture.create_from_image(img)
	return _tex[kind]
