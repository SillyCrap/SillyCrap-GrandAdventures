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
	var old_min := Vector3.INF
	var old_max := -Vector3.INF
	var new_min := Vector3.INF
	var new_max := -Vector3.INF
	for i in verts.size():
		var v: Vector3 = verts[i]
		var variation := noise.get_noise_3dv(v * 1.3)
		var legacy := 1.0 + variation * .45
		var old := Vector3(v.x * legacy * 1.15, v.y * legacy * .8, v.z * legacy)
		old_min = old_min.min(old)
		old_max = old_max.max(old)
		var n := 1.0 + variation * .34
		# Worn blocks, not noisy spheres. Each seed changes the bedding
		# angle and silhouette; the powder cap uses these exact vertices.
		var strike := v.y + sin(seed_ * 2.1 + 1.1) * (v.x * .35 + v.z * .26)
		var bed := smoothstep(-.58, -.17, strike) * (1.0-smoothstep(.16,.55,strike))
		var split := 1.0-smoothstep(.025,.46,absf(v.x + v.z * sin(seed_ * 1.17 + .74)))
		var ss := (n + .21 * bed - .14 * split)
		var x := v.x * ss * (1.13+.12*sin(seed_ * 1.31))
		var z := v.z * ss * (.90+.12*cos(seed_ * 2.05))
		var y := v.y * n * (.81+.08*sin(seed_*2.43))
		var shoulder := lerpf(y,clampf(y,-.64,.62),.72)
		moved[i] = Vector3(x, shoulder + .10 * v.z * sin(seed_ + .66), z)
		new_min = new_min.min(moved[i])
		new_max = new_max.max(moved[i])
	# Preserve every variant's extents and footprint against its existing
	# collider and any props seated against it.
	var fit := (old_max - old_min) / (new_max - new_min)
	for i in moved.size():
		moved[i] = old_min + (moved[i] - new_min) * fit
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


## Each span gets one cloth draw plus the sagging cord. Dye and wind
## phase live on the instances, so every panel can still move independently.
static var _flag: QuadMesh


static func flags(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.7)
	if n <= 0:
		return
	if not _flag:
		_flag = QuadMesh.new()
		_flag.size = Vector2(0.42,0.5)
		_flag.subdivide_width = 3
		_flag.subdivide_depth = 3
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = FLAG_SHADER
		_flag.material = mat
	var colours := [Color("#355791"),Color("#ece0c3"),Color("#bb3629"),Color("#298368"),Color("#dda338")]
	var span := MultiMesh.new()
	span.transform_format = MultiMesh.TRANSFORM_3D
	span.use_colors = true
	span.use_custom_data = true
	span.mesh = _flag
	span.instance_count = n
	var cord := preload("res://scripts/visual/painted_mesh.gd").new()
	var previous := a
	for k in n:
		var t := (k+1.0)/n
		var point := a.lerp(b,t)-Vector3.UP*sin(t*PI)*1.2
		var segment := point-previous
		var tangent := segment.normalized()
		var face := tangent.cross(Vector3.UP).normalized()
		if face.is_zero_approx():
			face = Vector3.BACK
		var basis := Basis(tangent,face.cross(tangent),face)
		var center := (previous+point)*0.5-basis.y*0.25
		span.set_instance_transform(k,Transform3D(basis,center))
		span.set_instance_color(k,colours[k%colours.size()])
		span.set_instance_custom_data(k,Color(fposmod(k*0.9,TAU)/TAU,0,0,1))
		cord.beam(previous,point,0.023,0.023,Color("#523321"))
		previous = point
	var cloth := MultiMeshInstance3D.new()
	cloth.name = "PrayerFlags"
	cloth.multimesh = span
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.extra_cull_margin = 1.1
	parent.add_child(cloth)
	cord.install(parent,"PrayerCord")


const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
global uniform vec3 wind;
void vertex() {
	float hang = clamp((0.25-VERTEX.y)*2.0,0.0,1.0);
	vec3 w = transpose(mat3(MODEL_MATRIX))*wind;
	float speed = length(wind);
	float wave = TIME*(4.0+speed)+INSTANCE_CUSTOM.r*TAU+VERTEX.x*6.0;
	float ripple = 0.06*(0.5+speed*0.1);
	VERTEX += vec3(w.x,0.0,w.z)*hang*0.05;
	VERTEX.z += sin(wave)*ripple*hang;
	VERTEX.y += hang*min(speed*0.03,0.2);
	NORMAL = normalize(vec3(-6.0*cos(wave)*ripple*hang,2.0*sin(wave)*ripple,1.0));
}
void fragment() {
	// Narrow woven border and a stamped mountain diamond. Filter the
	// small print away before it can sparkle in distant or split views.
	vec2 edge = min(UV,1.0-UV);
	float ink = 1.0-smoothstep(0.009,0.026,abs(min(edge.x,edge.y)-0.074));
	vec2 q = abs(UV-0.5);
	float stamp = 1.0-smoothstep(0.024,0.051,abs(q.x+q.y*1.2-0.205));
	float detail = 1.0-smoothstep(0.042,0.12,fwidth(UV.x)+fwidth(UV.y));
	vec3 dye = COLOR.rgb;
	ALBEDO = mix(dye,vec3(0.91,0.70,0.33),detail*max(ink,stamp)*0.69);
	ROUGHNESS = 0.88;
}
"""
