extends RefCounted
class_name BeeChamberTerraces
## Distant background geography from the Turtle painting: stone rooted into the
## cavern walls, with high service spans. Nothing here is a new gameplay route.

## Polar bearing, lip radius, top offset above chamber floor, half-width.
const SHELVES := [
	Vector4(0.377, 23.5, 7.2, 4.1), Vector4(2.890, 23.0, 7.8, 3.9),
	Vector4(3.820, 23.8, 8.7, 3.4), Vector4(5.403, 23.4, 8.3, 4.6),
]
const RING_OUTLINE := [
	Vector2(0.0,-0.45), Vector2(0.18,-1.0), Vector2(0.58,-0.91), Vector2(1.0,-0.78),
	Vector2(1.0,0.64), Vector2(0.72,0.96), Vector2(0.28,1.0), Vector2(0.08,0.57),
	Vector2(-0.02,0.13),
]
const STONE := Color(0.39,0.365,0.32)
const WOOD := Color(0.27,0.16,0.096)
const ROPE := Color(0.38,0.26,0.16)


static func dress(parent: Node3D, center: Vector3) -> void:
	var root := Node3D.new()
	root.name = "CaveWallTerraces"
	root.position = center
	parent.add_child(root)
	var geology := _surface()
	var spans := _surface()
	for i in range(SHELVES.size()):
		_shelf(geology, SHELVES[i], i)
		var main: Vector4 = SHELVES[i]
		var side := -1.0 if i % 2 else 1.0
		var split := Vector4(main.x + side * 0.165, main.y + 1.05, main.z * (0.48 if i % 2 else 0.57), main.w * 0.60)
		_shelf(geology, split, i + 12)
	_bridge(spans, _landing(SHELVES[1], 1.0), _landing(SHELVES[2], -1.0), 1.06, 1.70, 1)
	_bridge(spans, _landing(SHELVES[3], 1.0), _landing(SHELVES[0], -1.0), 0.88, 1.48, 7)
	_finish(root, geology, "GeologicMossShelves", true)
	_finish(root, spans, "HighRopeServiceSpans", false)


static func lip(index: int) -> Vector3:
	var s: Vector4 = SHELVES[index]
	return _polar(s.x, s.y, 0.0, s.z)


static func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _finish(root: Node3D, st: SurfaceTool, label: String, shelves: bool) -> void:
	st.generate_normals()
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = st.commit()
	if shelves:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 world_p;
float world_grain(vec3 p) {
	vec3 f = sin(p * vec3(4.1, 5.8, 3.7) + vec3(0.07, 2.9, 4.81));
	return (f.x * f.y + f.y * f.z + f.z * f.x) * 0.17 + 0.5;
}
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float crumb = world_grain(world_p * 0.63 + world_grain(world_p * 0.31) * 1.44);
	ALBEDO = COLOR.rgb * (0.74 + 0.35 * crumb + 0.13 * world_grain(world_p * 2.83));
	ROUGHNESS = 0.90;
	SPECULAR = 0.24;
}
"""
		var rock_mat := ShaderMaterial.new()
		rock_mat.shader = shader
		piece.material_override = rock_mat
	else:
		var surface := StandardMaterial3D.new()
		surface.vertex_color_use_as_albedo = true
		surface.vertex_color_is_srgb = true
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.roughness = 0.89
		piece.material_override = surface
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(piece)


static func _polar(a: float, radial: float, tangent: float, y: float) -> Vector3:
	var uv := Vector2(cos(a), sin(a)) * radial + Vector2(-sin(a), cos(a)) * tangent
	return Vector3(uv.x, y, uv.y)


static func _shelf(st: SurfaceTool, s: Vector4, id: int) -> void:
	# Ring loft from floor-locked foot through irregular ledge, front cut and cap.
	# The outer two thirds of this back edge are buried behind the chamber shell.
	var rings: Array[PackedVector3Array] = []
	var faces := RING_OUTLINE.size()
	for row in range(5):
		var pts := PackedVector3Array()
		var lip_offset := [1.80, 1.17, 0.83, -0.10, 0.0]
		var y_offset := [-s.z - 0.12, -s.z * 0.70, -s.z * 0.36, -0.51, 0.0]
		var base_width := [0.90, 0.76, 0.84, 1.0, 0.95]
		for i in range(faces):
			var p: Vector2 = RING_OUTLINE[i]
			var r := lerpf(s.y + float(lip_offset[row]), 32.4, p.x)
			var wobble := float(sin(float(i) * 1.65 + id))
			var width := p.y * s.w * float(base_width[row]) * (0.92 + wobble * 0.10)
			var h := s.z + float(y_offset[row])
			if row > 0 and row < 4:
				r += sin(float(row + i) * 2.21 + id) * 0.34
				h += wobble * 0.28
			elif row == 4:
				h += sin(float(i) * 1.91 + id) * 0.016
			pts.append(_polar(s.x, r, width, h))
		rings.append(pts)
	for row in range(4):
		for i in range(faces):
			var j := (i + 1) % faces
			var color := STONE.lerp(Color(0.55,0.47,0.39), 0.30 + sin(float(i) * 2.89 + id) * 0.20)
			color = color.darkened(0.36 - float(row) * 0.065)
			_quad(st, rings[row][i], rings[row][j], rings[row + 1][i], rings[row + 1][j], color)
	var cap := _polar(s.x, s.y + 2.2, 0.0, s.z)
	for i in range(faces):
		_tri(st, cap, rings[4][i], rings[4][(i + 1) % faces], STONE.lightened(0.13))
	# Damp pockets curl around the lip in pockets; center stays exposed as a spill notch.
	for k in range(5):
		var side := -1.0 if k % 2 else 1.0
		var tangent := side * s.w * (0.34 + 0.10 * float(k % 3))
		var at := _polar(s.x, s.y + 1.42 + float(k % 3) * 0.79, tangent, s.z + 0.038)
		var moss_color := Color(0.23,0.28,0.129).lerp(Color(0.36,0.42,0.23), float(k % 3) * 0.22)
		_moss(st, at, 0.54 + 0.25 * float(k % 3), moss_color, id + k)
		if k in [0, 3]:
			for j in range(3):
				var bump := Vector3(cos(j * 2.29), 0.0, sin(j * 2.29)) * 0.31
				_mushroom(st, at + bump, 0.27 + 0.095 * float((j + id) % 3))


static func _moss(st: SurfaceTool, at: Vector3, radius: float, color: Color, id: int) -> void:
	var midpoint := at + Vector3.UP * 0.09
	for j in range(8):
		var a := _moss_edge(at, radius, id, j)
		var b := _moss_edge(at, radius, id, (j + 1) % 8)
		_tri(st, midpoint, b, a, color.lightened(float(j % 3) * 0.037))


static func _moss_edge(at: Vector3, r: float, id: int, j: int) -> Vector3:
	var a := TAU * float(j) / 8.0
	var b := r * (0.87 + sin(float(j) * 2.1 + id) * 0.20)
	return at + Vector3(cos(a) * b, 0.0, sin(a) * b * 0.72)


static func _mushroom(st: SurfaceTool, at: Vector3, h: float) -> void:
	var top := at + Vector3(0.026, h, -0.018)
	_tube(st, at, top, 0.030, Color(0.41,0.36,0.24), 5)
	for j in range(6):
		var a := TAU * float(j) / 6.0
		var b := TAU * float(j + 1) / 6.0
		var p := top + Vector3(cos(a),0.0,sin(a)) * h * 0.39
		var q := top + Vector3(cos(b),0.0,sin(b)) * h * 0.39
		_tri(st, top + Vector3.UP * h * 0.29, q, p, Color(0.64,0.48,0.22))


static func _landing(s: Vector4, side: float) -> Vector3:
	return _polar(s.x, s.y + 2.3, s.w * 0.55 * side, s.z + 0.065)


static func _bridge(st: SurfaceTool, a: Vector3, b: Vector3, width: float, sag: float, id: int) -> void:
	var long := Vector3(b.x-a.x,0.0,b.z-a.z).normalized()
	var cross := long.cross(Vector3.UP)
	var steps := clampi(roundi(a.distance_to(b) / 0.46), 16, 45)
	var rope_step := 3
	var frame := Transform3D(Basis(long,Vector3.UP,cross),Vector3.ZERO)
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var p := _bridge_at(a,b,sag,t)
		var variation := sin(float(i)*2.45 + id)
		var hue := WOOD.lerp(Color(0.53,0.36,0.21), 0.35 + variation * 0.16)
		var span := width * (1.0 + variation * 0.045)
		_box(st, p, Vector3(a.distance_to(b) / float(steps) * 0.82, 0.067, span), frame.basis, hue)
		if i == steps or i % rope_step == 0:
			for sign_: float in [-1.0,1.0]:
				var rope_base := p + cross * sign_ * width * 0.49
				var post := i == 0 or i == steps
				var post_height := 1.00 if post else 0.85
				_tube(st, rope_base - Vector3.UP * 0.11, rope_base + Vector3.UP * post_height,
					0.071 if post else 0.018, hue if post else ROPE, 5 if post else 3)
		if i < steps:
			for sign_: float in [-1.0,1.0]:
				var offset := cross * sign_ * width * 0.49
				var next := _bridge_at(a,b,sag,float(i+1)/float(steps))
				_tube(st,p+offset-Vector3.UP*0.045,next+offset-Vector3.UP*0.045,0.033,ROPE,3)
				_tube(st,p+offset+Vector3.UP*0.84,next+offset+Vector3.UP*0.84,0.023,ROPE.lightened(0.12),3)


static func _bridge_at(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b,t) - Vector3.UP * (4.0 * t * (1.0-t) * sag)


static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color, sides: int) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.UP)
	if u.length_squared() < 0.01:
		u = axis.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := axis.cross(u)
	for i in range(sides):
		var t := TAU * float(i) / float(sides)
		var q := TAU * float(i+1) / float(sides)
		var x := (u*cos(t) + v*sin(t)) * r
		var y := (u*cos(q) + v*sin(q)) * r
		_quad(st,a+x,a+y,b+x,b+y,c)


static func _box(st: SurfaceTool, p: Vector3, size: Vector3, axes: Basis, c: Color) -> void:
	var ex := axes.x * size.x * 0.5
	var ey := axes.y * size.y * 0.5
	var ez := axes.z * size.z * 0.5
	var a := p-ex+ey-ez
	var b := p+ex+ey-ez
	var e := p-ex+ey+ez
	var f := p+ex+ey+ez
	_quad(st,a,b,e,f,c)
	_quad(st,a-2.0*ey,e-2.0*ey,b-2.0*ey,f-2.0*ey,c.darkened(0.22))
	_quad(st,a,a-2.0*ey,b,b-2.0*ey,c.darkened(0.13))
	_quad(st,e,f,e-2.0*ey,f-2.0*ey,c.darkened(0.13))
	_quad(st,a,e,a-2.0*ey,e-2.0*ey,c)
	_quad(st,b,b-2.0*ey,f,f-2.0*ey,c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(st,a,b,c,tint)
	_tri(st,b,d,c,tint.darkened(0.024))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	if (b-a).cross(c-a).length_squared() < 0.00000001:
		return
	for p: Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)
