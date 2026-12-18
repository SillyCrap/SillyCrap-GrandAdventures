extends RefCounted
class_name Decor
## Hand-made-looking bits built in code: lumpy rocks (a few shapes, reused), snowdrifts, icicles,
## fence rails and strings of prayer flags.

static var _rocks: Array[Mesh] = []
static var _rock_caps: Array[Mesh] = []
static var _snow_fades: Dictionary = {}


## Reuse the same rocky silhouette and its conforming powder coat.
static func rock_mesh(i: int) -> Mesh:
	if _rocks.is_empty():
		for k in 4:
			_rocks.append(_make_rock(k, false))
	return _rocks[posmod(i, _rocks.size())]


static func _rock_powder_mesh(i: int) -> Mesh:
	if _rock_caps.is_empty():
		for k in 4:
			_rock_caps.append(_make_rock(k, true))
	return _rock_caps[posmod(i, _rock_caps.size())]


static func _feather_snow(snow: StandardMaterial3D) -> StandardMaterial3D:
	if not _snow_fades.has(snow):
		if _snow_fades.size() >= 8:
			_snow_fades.clear()
		var m := snow.duplicate() as StandardMaterial3D
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_snow_fades[snow] = m
	return _snow_fades[snow] as StandardMaterial3D


static func _make_rock(seed_: int, powder: bool) -> Mesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0; sphere.height = 2.0; sphere.radial_segments = 16; sphere.rings = 9
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new(); noise.seed = seed_ * 17 + 3; noise.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var moved := PackedVector3Array()
	moved.resize(verts.size())
	for i in verts.size():
		var v: Vector3 = verts[i]
		var n := 1.0 + noise.get_noise_3dv(v * 1.3) * 0.45
		moved[i] = Vector3(v.x * n * 1.15, v.y * n * 0.8, v.z * n)
	for t in range(0, idx.size(), 3):
		var ia := idx[t]
		var ib := idx[t + 1]
		var ic := idx[t + 2]
		var face := (moved[ib] - moved[ia]).cross(moved[ic] - moved[ia]).normalized()
		var outward := (verts[ia] + verts[ib] + verts[ic]).normalized()
		if face.dot(outward) < 0.0:
			face = -face
		if face.length_squared() < 0.1:
			face = outward
		for corner in [ia, ib, ic]:
			var v: Vector3 = moved[corner]
			var src: Vector3 = verts[corner]
			var rounded := Vector3(src.x / 1.15, src.y / 0.8, src.z).normalized()
			# Smooth the harsh triangle seam, but leave the shape and some face definition.
			# The stone shader displaces along NORMAL. Each copy of a shared
			# vertex must have the same normal or the triangular seams open up.
			# The shader recovers rock facets after displacement.
			var n := face.lerp(rounded, 0.72).normalized() if powder else rounded
			if powder:
				var skirt := v.y + noise.get_noise_3dv(v * 2.8) * 0.11
				var alpha := smoothstep(0.035, 0.55, skirt) * smoothstep(-0.10, 0.58, n.y)
				st.set_color(Color(1.0, 1.0, 1.0, alpha))
				v += rounded * 0.026
			st.set_normal(n)
			st.set_uv(Vector2(v.x, v.z) * 0.5)
			st.add_vertex(v)
	return st.commit()


## A rock at [at] (its base), [size] metres across, with snow on top. Solid if [solid].
static func rock(parent: Node3D, at: Vector3, size: float, mat: Material, snow: Material, i: int, solid := true) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.position = at
	body.rotation.y = float(i) * 1.7
	var mi := MeshInstance3D.new()
	mi.mesh = rock_mesh(i)
	mi.material_override = mat
	mi.scale = Vector3.ONE * size * 0.5
	mi.position.y = size * 0.25
	body.add_child(mi)
	var embedded_snow := false
	if mat is ShaderMaterial:
		var snow_amount = (mat as ShaderMaterial).get_shader_parameter("snow")
		embedded_snow = typeof(snow_amount) == TYPE_FLOAT and float(snow_amount) > 0.0
	if snow is StandardMaterial3D and not embedded_snow:
		var cap := MeshInstance3D.new()
		cap.mesh = _rock_powder_mesh(i)
		cap.material_override = _feather_snow(snow as StandardMaterial3D)
		cap.scale = mi.scale
		cap.position = mi.position
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(cap)
	if solid:
		var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = size * 0.45
		cs.shape = sh; cs.position.y = size * 0.25
		body.add_child(cs)
	parent.add_child(body)
	return body


## A render-only drift with a high shoulder, a long tail, and an edge buried
## just below the floor. Keep the existing footprint and reuse three meshes.
static var _drifts: Array[Mesh] = []


static func drift(parent: Node3D, at: Vector3, length: float, snow: Material, yaw := 0.0) -> void:
	if _drifts.is_empty():
		for k in 3:
			_drifts.append(_make_drift(k))
	var index := posmod(roundi(at.x * 17.0 + at.z * 7.0), _drifts.size())
	var mi := MeshInstance3D.new()
	mi.mesh = _drifts[index]
	mi.material_override = _feather_snow(snow as StandardMaterial3D) if snow is StandardMaterial3D else snow
	mi.scale = Vector3(length * 0.5, 1.0, 1.1)
	mi.position = at
	mi.rotation.y = yaw
	parent.add_child(mi)


static func _make_drift(variant: int) -> Mesh:
	const RINGS := 9
	const SPOKES := 36
	var phase := variant * 1.71
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_drift_vertex(st, Vector2.ZERO, 0.0, phase)
	for ring in range(1, RINGS + 1):
		var t := float(ring) / RINGS
		for spoke in SPOKES:
			var a := TAU * float(spoke) / SPOKES
			var edge := 0.92 + 0.07 * sin(3.0 * a + phase) + 0.033 * cos(5.0 * a - phase)
			_drift_vertex(st, Vector2(cos(a), sin(a)) * edge * t, t, phase)
	for spoke in SPOKES:
		st.add_index(0); st.add_index(1 + spoke); st.add_index(1 + (spoke + 1) % SPOKES)
	for ring in range(1, RINGS):
		var inner := 1 + (ring - 1) * SPOKES
		var outer := inner + SPOKES
		for spoke in SPOKES:
			var next := (spoke + 1) % SPOKES
			st.add_index(inner + spoke); st.add_index(outer + spoke); st.add_index(outer + next)
			st.add_index(inner + spoke); st.add_index(outer + next); st.add_index(inner + next)
	st.generate_normals()
	return st.commit()


static func _drift_vertex(st: SurfaceTool, p: Vector2, t: float, phase: float) -> void:
	var shoulder := exp(-Vector2((p.x + 0.29) * 2.2, (p.y - 0.055 * sin(phase)) * 2.4).length_squared())
	var tail := exp(-Vector2((p.x - 0.29) * 2.45, (p.y + 0.16) * 2.6).length_squared())
	var taper := 1.0 - smoothstep(0.59, 1.0, t)
	var height := -0.055 + taper * (0.13 + 0.32 * shoulder + 0.16 * tail)
	var fade := 1.0 - smoothstep(0.43, 0.93, t)
	st.set_color(Color(1.0, 1.0, 1.0, fade))
	st.set_uv(p * 0.5 + Vector2.ONE * 0.5)
	st.add_vertex(Vector3(p.x, height, p.y))


## Icicles along an edge from [a] to [b] (hanging down).
static func icicles(parent: Node3D, a: Vector3, b: Vector3, ice: Material, rng: RandomNumberGenerator) -> void:
	var n := int(a.distance_to(b) / 0.35)
	for k in n:
		var t := (k + rng.randf()) / float(n)
		var len_ := rng.randf_range(0.2, 0.75)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = rng.randf_range(0.04, 0.08); cm.bottom_radius = 0.0; cm.height = len_
		cm.radial_segments = 5; cm.rings = 1; cm.material = ice
		mi.mesh = cm
		mi.position = a.lerp(b, t) - Vector3(0, len_ * 0.5, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


## A wooden fence from [a] to [b] (on the ground).
static func fence(parent: Node3D, a: Vector3, b: Vector3, wood: Material) -> void:
	var n := maxi(1, int(a.distance_to(b) / 2.0))
	for k in n + 1:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.14, 1.1, 0.14); pm.material = wood
		post.mesh = pm
		post.position = a.lerp(b, float(k) / n) + Vector3(0, 0.55, 0)
		post.rotation.z = randf_range(-0.06, 0.06)
		parent.add_child(post)
	var body := StaticBody3D.new()                                   # solid: you bump into a fence
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.2, 1.1, a.distance_to(b))
	cs.shape = bs
	body.add_child(cs)
	body.position = (a + b) * 0.5 + Vector3(0, 0.55, 0)
	var dir := b - a
	body.rotation.y = atan2(dir.x, dir.z)
	parent.add_child(body)
	for h in [0.45, 0.9]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(0.08, 0.1, a.distance_to(b)); rm.material = wood
		rail.mesh = rm
		var d := b - a
		rail.position = (a + b) * 0.5 + Vector3(0, h, 0)
		rail.rotation.y = atan2(d.x, d.z)                       # the rail runs along its own Z
		parent.add_child(rail)


## A string of little prayer flags from [a] to [b], sagging in the middle.
static func flags(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var colours := [Color(0.2, 0.45, 0.9), Color(0.95, 0.95, 0.95), Color(0.85, 0.15, 0.15), Color(0.2, 0.7, 0.3), Color(0.98, 0.8, 0.15)]
	var n := int(a.distance_to(b) / 0.7)
	for k in n:
		var t := (k + 0.5) / float(n)
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 1.2, 0)
		var f := MeshInstance3D.new()
		var qm := QuadMesh.new(); qm.size = Vector2(0.42, 0.5); qm.subdivide_width = 3; qm.subdivide_depth = 3
		var mat := ShaderMaterial.new()
		mat.shader = _flag_shader()
		mat.set_shader_parameter("colour", colours[k % colours.size()])
		mat.set_shader_parameter("phase", float(k) * 0.9)
		qm.material = mat
		f.mesh = qm
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var perp := (b - a).cross(Vector3.UP).normalized()
		f.position = p - Vector3(0, 0.27, 0)
		f.rotation.y = atan2(perp.x, perp.z)                     # the flag faces across the string
		parent.add_child(f)


static var _flag_sh: Shader


## Flags hang from their top edge and stream out on the wind, rippling.
static func _flag_shader() -> Shader:
	if _flag_sh == null:
		_flag_sh = Shader.new()
		_flag_sh.code = """
shader_type spatial;
render_mode cull_disabled;
global uniform vec3 wind;
uniform vec4 colour : source_color;
uniform float phase;
void vertex() {
	float hang = clamp((0.25 - VERTEX.y) / 0.5, 0.0, 1.0);          // 0 at the string, 1 at the free edge
	vec3 w = (inverse(MODEL_MATRIX) * vec4(wind, 0.0)).xyz;
	float s = length(wind);
	float ripple = sin(TIME * (4.0 + s) + phase + VERTEX.x * 6.0) * 0.06 * (0.5 + s * 0.1);
	VERTEX += vec3(w.x, 0.0, w.z) * hang * 0.05 + vec3(0.0, 0.0, ripple * hang);
	VERTEX.y += hang * min(s * 0.03, 0.2);                           // lifted out by a strong wind
}
void fragment() {
	ALBEDO = colour.rgb;
	ROUGHNESS = 0.8;
}
"""
	return _flag_sh
