extends RefCounted
## Clean architectural meshes on the existing shrine rock. Model-scale units, +Z is the court.
## The original rock mesh still supplies the courtyard, steps and collision. All pieces here are visual only.

const PATINA := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float uv_scale = 29.0;
uniform float weathering = 0.7;
uniform float surface_roughness = 0.85;
uniform bool long_grain = false;
uniform bool roof_lichen = false;
varying vec3 p_local;
varying vec3 n_local;
void vertex() {
	p_local = VERTEX;
	n_local = NORMAL;
}
void fragment() {
	vec3 blend = pow(abs(normalize(n_local)), vec3(4.0));
	blend /= max(dot(blend, vec3(1.0)), 0.001);
	vec3 q = p_local * uv_scale;
	vec2 side_x = long_grain ? q.yz * vec2(0.36, 1.4) : q.yz;
	vec2 side_z = long_grain ? q.yx * vec2(0.36, 1.4) : q.xy;
	vec3 texel = texture(grain, side_x).rgb * blend.x + texture(grain, q.xz).rgb * blend.y + texture(grain, side_z).rgb * blend.z;
	float tone = clamp(dot(texel, vec3(0.21, 0.72, 0.07)) * 1.6 + 0.57, 0.52, 1.17);
	float wear = 0.93 + 0.065 * sin(q.x * 0.41 + q.y * 1.41) * sin(q.z * 0.96 - q.y * 0.37);
	ALBEDO = COLOR.rgb * mix(1.0, tone * wear, weathering);
	ROUGHNESS = clamp(surface_roughness + (0.23 - tone * 0.22), 0.32, 0.98);
	if (roof_lichen) {
		// Broad uneven shelter pockets. Texel value breaks up the edges of the patch,
		// preserving individual tile ribs without an extra texture lookup.
		float pocket = sin(p_local.x * 28.0 + 1.3 * sin(p_local.z * 18.0))
			+ 0.64 * sin(p_local.z * 39.0 - p_local.x * 13.0);
		float moss = smoothstep(0.47, 1.28, pocket + 0.26 * tone);
		moss *= smoothstep(0.34, 0.81, normalize(n_local).y);
		ALBEDO = mix(ALBEDO, vec3(0.20, 0.24, 0.095) * (0.73 + 0.27 * tone), moss * 0.59);
		ROUGHNESS = mix(ROUGHNESS, 0.93, moss);
	}
}
"""

var _batches: Dictionary = {}
var _colors := {
	"wood": Color(0.23, 0.131, 0.085), "red": Color(0.33, 0.131, 0.091),
	"gold": Color(0.54, 0.359, 0.153), "stone": Color(0.36, 0.365, 0.32),
	"shadow": Color(0.105, 0.062, 0.047), "panel": Color(0.57, 0.48, 0.32),
	"roof": Color(0.213, 0.238, 0.206), "flag": Color(0.50, 0.17, 0.116),
	"paper": Color(0.89, 0.43, 0.16),
}


static func _replace(p: Vector3) -> bool:
	# Tight limits around the distorted architecture, away from the terraced rockwork and its greenery.
	var hall := p.x > -0.73 and p.x < -0.08 and p.z > -0.095 and p.z < 0.385 and p.y > 0.335
	var temple := p.x > 0.16 and p.x < 0.79 and p.z > -0.264 and p.z < 0.273 and p.y > 0.348
	var walk := p.x >= -0.08 and p.x <= 0.20 and p.z > -0.10 and p.z < 0.22 and p.y > 0.39 and p.y < 0.59
	return hall or temple or walk


static func trim_old(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if index.is_empty():
			index.resize(vertices.size())
			for i in index.size():
				index[i] = i
		var keep := PackedInt32Array()
		for i in range(0, index.size() - 2, 3):
			var a := vertices[index[i]]
			var b := vertices[index[i + 1]]
			var c := vertices[index[i + 2]]
			var count := int(_replace(a)) + int(_replace(b)) + int(_replace(c))
			if count >= 2 and _replace((a + b + c) / 3.0):
				continue
			keep.append(index[i])
			keep.append(index[i + 1])
			keep.append(index[i + 2])
		arrays[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out


func build() -> MeshInstance3D:
	_hall(Vector3(-0.399, 0.352, 0.142), Vector2(0.247, 0.168), 0.120, false)
	_hall(Vector3(0.461, 0.362, 0.013), Vector2(0.239, 0.190), 0.246, true)
	_gallery()
	_flags()

	var out := ArrayMesh.new()
	for material: String in _batches:
		var st: SurfaceTool = _batches[material]
		st.set_material(_material(material))
		st.generate_normals()
		st.commit(out)
	var mi := MeshInstance3D.new()
	mi.name = "ShrineArchitecture"
	mi.mesh = out
	return mi


func _material(material: String) -> Material:
	if material in ["wood", "red", "stone", "roof", "panel", "flag"]:
		return _weathered(material)
	return _plain(material)

func _weathered(material: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = PATINA
	var mat := ShaderMaterial.new()
	mat.shader = shader
	match material:
		"wood", "red":
			mat.set_shader_parameter("grain", Mats.wood_texture())
			mat.set_shader_parameter("long_grain", true)
			mat.set_shader_parameter("weathering", 0.81)
		"stone":
			mat.set_shader_parameter("grain", Mats.stone_texture())
			mat.set_shader_parameter("uv_scale", 28.0)
			mat.set_shader_parameter("weathering", 0.91)
		"roof":
			var slate := Mats.painted("tiles")
			if slate == null:
				slate = Mats.tile_texture(Color(0.32, 0.38, 0.31))
			mat.set_shader_parameter("grain", slate)
			mat.set_shader_parameter("uv_scale", 31.0)
			mat.set_shader_parameter("surface_roughness", 0.77)
			mat.set_shader_parameter("roof_lichen", true)
		"panel", "flag":
			mat.set_shader_parameter("grain", Mats.plaster_texture())
			mat.set_shader_parameter("uv_scale", 32.0)
			mat.set_shader_parameter("weathering", 0.52)
	return mat


func _plain(material: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.82
	if material == "gold":
		mat.metallic = 0.55
		mat.roughness = 0.54
	elif material == "paper":
		mat.emission_enabled = true
		mat.emission = Color(0.97, 0.31, 0.10)
		mat.emission_energy_multiplier = 0.65
	return mat


func _hall(base: Vector3, half: Vector2, wall_h: float, tall: bool) -> void:
	var hx := half.x
	var hz := half.y
	_box(base - Vector3(0.0, 0.012, 0.0), Vector3(hx + 0.014, 0.014, hz + 0.018), "stone")
	_box(base + Vector3(0.0, 0.004, 0.0), Vector3(hx + 0.019, 0.006, hz + 0.025), "wood")
	# Broad plinth feet continue down into the source rock so the new front is not perched in mid-air.
	for side in [-1.0, 1.0]:
		var s: float = side
		for depth in [-0.63, 0.73]:
			var x := base.x + s * hx * 0.78
			var z: float = base.z + hz * depth
			_box(Vector3(x, base.y - 0.073, z), Vector3(0.041, 0.057, 0.038), "stone")
			_box(Vector3(x, base.y - 0.029, z), Vector3(0.047, 0.011, 0.043), "stone")
			_box(Vector3(x, base.y - 0.090, z), Vector3(0.043, 0.004, 0.040), "shadow")
	var y := base.y + wall_h
	for side in [-1.0, 1.0]:
		var s: float = side
		for ratio in [-0.94, -0.36, 0.36, 0.94]:
			var x: float = ratio * hx
			_box(Vector3(base.x + x, base.y + wall_h * 0.5, base.z + s * hz * 0.935),
				Vector3(0.013, wall_h * 0.50, 0.013), "red")
			_box(Vector3(base.x + x, base.y + 0.014, base.z + s * hz * 0.935),
				Vector3(0.016, 0.018, 0.016), "stone")
			_box(Vector3(base.x + x, y - 0.014, base.z + s * hz * 0.935),
				Vector3(0.018, 0.024, 0.020), "wood")
		_box(Vector3(base.x + s * hx * 0.94, base.y + wall_h * 0.47, base.z),
			Vector3(0.0045, wall_h * 0.45, hz * 0.84), "panel")
		_screen(Vector3(base.x + s * hx * 0.95, base.y + wall_h * 0.56, base.z),
			Vector2(hz * 1.15, wall_h * 0.52), true)
		_box(Vector3(base.x + s * hx * 0.55, base.y + wall_h * 0.46, base.z + hz * 0.81),
			Vector3(hx * 0.26, wall_h * 0.45, 0.005), "panel")
		_screen(Vector3(base.x + s * hx * 0.55, base.y + wall_h * 0.54, base.z + hz * 0.85),
			Vector2(hx * 0.44, wall_h * 0.53), false)
		_lantern(Vector3(base.x + s * hx * 0.72, y - 0.060, base.z + hz + 0.033), 1.0 if tall else 0.84)
	_box(Vector3(base.x, base.y + wall_h * 0.48, base.z - hz * 0.88),
		Vector3(hx * 0.94, wall_h * 0.46, 0.007), "shadow")
	_box(Vector3(base.x, base.y + wall_h * 0.42, base.z - hz * 0.23),
		Vector3(hx * 0.41, wall_h * 0.42, 0.006), "shadow")
	_box(Vector3(base.x, base.y + 0.028, base.z - hz * 0.08),
		Vector3(hx * 0.24, 0.024, hz * 0.23), "stone")
	_box(Vector3(base.x, base.y + 0.058, base.z - hz * 0.106),
		Vector3(hx * 0.19, 0.010, hz * 0.20), "gold")
	_beams(Vector3(base.x, y - 0.013, base.z), half, 0.92)
	_roof(Vector3(base.x, y + 0.002, base.z), half + Vector2(0.045, 0.046), 0.076 if tall else 0.064)
	var upper := Vector3(base.x, y + 0.078, base.z - 0.009)
	_box(upper + Vector3(0.0, 0.023, 0.0), Vector3(hx * 0.71, 0.059, hz * 0.63), "red")
	for j in 5:
		var px := upper.x + (float(j) - 2.0) * hx * 0.27
		_screen(Vector3(px, upper.y + 0.027, upper.z + hz * 0.64), Vector2(hx * 0.21, 0.046), false)
	_beams(upper + Vector3(0.0, 0.077, 0.0), half * Vector2(0.71, 0.63), 0.70)
	_roof(upper + Vector3(0.0, 0.093, 0.0), half * Vector2(0.76, 0.71) + Vector2(0.034, 0.035),
		0.083 if tall else 0.062)
	if tall:
		for side in [-1.0, 1.0]:
			var s: float = side
			_banner(Vector3(base.x + s * hx * 0.40, y - 0.017, base.z + hz + 0.027), Vector2(0.072, 0.156), s)
		_box(Vector3(base.x, y - 0.056, base.z + hz * 1.05), Vector3(0.059, 0.027, 0.006), "wood")
		_box(Vector3(base.x, y - 0.056, base.z + hz * 1.09), Vector3(0.049, 0.018, 0.0028), "gold")
		_box(Vector3(base.x, y - 0.056, base.z + hz * 1.11), Vector3(0.043, 0.013, 0.0028), "red")
		for side in [-1.0, 1.0]:
			var s: float = side
			var center := Vector3(base.x + s * 0.019, y - 0.056, base.z + hz * 1.135)
			_box(center, Vector3(0.0098, 0.0027, 0.0027), "gold", Basis(Vector3.BACK, s * 0.47))
			_box(center + Vector3(0.0, -0.007, 0.0), Vector3(0.006, 0.002, 0.0027), "gold")


func _beams(mid: Vector3, half: Vector2, size: float) -> void:
	for side in [-1.0, 1.0]:
		var s: float = side
		_box(mid + Vector3(0.0, 0.0, s * half.y), Vector3(half.x + 0.024, 0.013 * size, 0.012), "wood")
		_box(mid + Vector3(s * half.x, 0.0, 0.0), Vector3(0.012, 0.013 * size, half.y + 0.023), "wood")
		_box(mid + Vector3(0.0, -0.0005, s * (half.y + 0.009)),
			Vector3(half.x * 0.97, 0.0029, 0.0044), "gold")
		for i in 11:
			_box(mid + Vector3((float(i) - 5.0) * half.x * 0.18, -0.017, s * (half.y + 0.008)),
				Vector3(0.0058, 0.012, 0.016), "gold" if i % 3 == 1 else "wood")


func _roof(at: Vector3, eave: Vector2, rise: float) -> void:
	var rim := [
		Vector3(-eave.x, 0.0, eave.y), Vector3(eave.x, 0.0, eave.y),
		Vector3(eave.x, 0.0, -eave.y), Vector3(-eave.x, 0.0, -eave.y)]
	for side in 4:
		var a: Vector3 = rim[side]
		var b: Vector3 = rim[(side + 1) % 4]
		var count := 34 if side % 2 == 0 else 22
		for col in count:
			for row in 10:
				var u0 := float(col) / count
				var u1 := float(col + 1) / count
				var um := (u0 + u1) * 0.5
				var v0 := float(row) * 0.1
				var v1 := float(row + 1) * 0.1
				var hue := Color(0.105, 0.195, 0.151).lerp(Color(0.29, 0.39, 0.31),
					0.38 + 0.17 * sin(col * 2.17 + row * 3.07) + v0 * 0.38)
				var p0 := at + _roof_pos(a, b, u0, v0, rise, 0.0)
				var p1 := at + _roof_pos(a, b, um, v0, rise, 0.0040)
				var p2 := at + _roof_pos(a, b, u1, v0, rise, 0.0)
				var q0 := at + _roof_pos(a, b, u0, v1, rise, 0.0)
				var q1 := at + _roof_pos(a, b, um, v1, rise, 0.0036)
				var q2 := at + _roof_pos(a, b, u1, v1, rise, 0.0)
				_quad("roof", p0, q0, q1, p1, hue.darkened(0.10))
				_quad("roof", p1, q1, q2, p2, hue)
		for part in 10:
			var a0 := at + _roof_pos(a, b, float(part) / 10, 0.0, rise, -0.003)
			var a1 := at + _roof_pos(a, b, float(part + 1) / 10, 0.0, rise, -0.003)
			_segment(a0, a1, 0.0056, "wood")
			_segment(a0 + Vector3.UP * 0.004, a1 + Vector3.UP * 0.004, 0.0025, "gold")
		var tip := at + _roof_pos(a, b, 0.0, 0.0, rise, 0.0)
		var shoulder := at + _roof_pos(a, b, 0.0, 0.23, rise, 0.003)
		_segment(shoulder, tip, 0.0048, "roof")
		_segment(tip, tip + Vector3(signf(tip.x - at.x) * 0.014, 0.020,
			signf(tip.z - at.z) * 0.013), 0.0042, "roof")
	var ridge_w := eave.x * 0.51
	var ridge := at + Vector3.UP * (rise + 0.007)
	_segment(ridge - Vector3(ridge_w, 0.0, 0.0), ridge + Vector3(ridge_w, 0.0, 0.0), 0.0065, "roof")
	for s in [-1.0, 1.0]:
		var side: float = s
		var foot := ridge + Vector3(ridge_w * side, 0.0, 0.0)
		_segment(foot, foot + Vector3(side * 0.029, 0.017, 0.0), 0.0060, "roof")
		_segment(foot + Vector3(side * 0.029, 0.017, 0.0), foot + Vector3(side * 0.032, 0.032, 0.0), 0.0038, "gold")


static func _roof_pos(a: Vector3, b: Vector3, u: float, v: float, rise: float, groove: float) -> Vector3:
	var e := a.lerp(b, u)
	var p := e.lerp(Vector3(e.x * 0.51, 0.0, 0.0), v)
	p.y = rise * pow(v, 0.89) + pow(absf(2.0 * u - 1.0), 4.0) * pow(1.0 - v, 3.0) * 0.026 + groove
	return p


func _gallery() -> void:
	var at := Vector3(0.060, 0.432, 0.071)
	_box(at - Vector3.UP * 0.034, Vector3(0.224, 0.013, 0.068), "wood")
	for i in 7:
		var x := (float(i) - 3.0) * 0.067 + at.x
		_box(Vector3(x, at.y + 0.035, at.z + 0.063), Vector3(0.008, 0.078, 0.008), "red")
		_box(Vector3(x, at.y + 0.035, at.z - 0.063), Vector3(0.008, 0.078, 0.008), "red")
	_box(at + Vector3(0.0, 0.001, 0.066), Vector3(0.228, 0.005, 0.006), "wood")
	_roof(at + Vector3.UP * 0.108, Vector2(0.246, 0.104), 0.052)


func _flags() -> void:
	var origin := Vector3(-0.19, 0.658, 0.278)
	for i in 12:
		var t := float(i) / 12.0
		var a := origin + Vector3(t * 0.60, -0.075 * sin(t * PI), 0.0)
		var t2 := float(i + 1) / 12.0
		var b := origin + Vector3(t2 * 0.60, -0.075 * sin(t2 * PI), 0.0)
		_segment(a, b, 0.0017, "wood")
		var p := a.lerp(b, 0.27)
		var q := a.lerp(b, 0.82)
		var hue := Color(0.54, 0.16, 0.10) if i % 3 == 0 else (Color(0.64, 0.44, 0.14) if i % 3 == 1 else Color(0.25, 0.42, 0.32))
		_tri("flag", p, q, (p + q) * 0.5 + Vector3(0.005, -0.053, 0.007), hue)


func _banner(at: Vector3, span: Vector2, side: float) -> void:
	for i in 10:
		var t0 := float(i) / 10.0
		var t1 := float(i + 1) / 10.0
		var p := at + Vector3(span.x * (t0 - 0.5), 0.0, 0.006 * cos(t0 * TAU * 2.0))
		var q := at + Vector3(span.x * (t1 - 0.5), 0.0, 0.006 * cos(t1 * TAU * 2.0))
		var a := p + Vector3(side * 0.019, -span.y * (0.91 + 0.09 * sin(t0 * PI)), 0.008)
		var b := q + Vector3(side * 0.019, -span.y * (0.91 + 0.09 * sin(t1 * PI)), 0.008)
		var hue: Color = _colors["gold"] if i == 0 or i == 9 else _colors["flag"]
		_quad("flag", p, q, b, a, hue * (0.91 + 0.085 * sin(t0 * TAU * 3.0)))


func _screen(at: Vector3, span: Vector2, side: bool) -> void:
	var axis := Vector3.FORWARD if side else Vector3.RIGHT
	var out := Vector3.RIGHT if side else Vector3.BACK
	var pose := Basis(Vector3.UP, PI * 0.5) if side else Basis.IDENTITY
	_box(at, Vector3(span.x * 0.5, span.y * 0.5, 0.004), "shadow", pose)
	for i in 5:
		var p := at + axis * ((float(i) - 2.0) * span.x * 0.23)
		_box(p + out * 0.0037, Vector3(0.002, span.y * 0.54, 0.0027), "wood", pose)
	for i in 3:
		_box(at + Vector3.UP * ((float(i) - 1.0) * span.y * 0.48) + out * 0.0045,
			Vector3(span.x * 0.52, 0.0023, 0.0025), "red", pose)


func _lantern(at: Vector3, size: float) -> void:
	_box(at, Vector3(0.011, 0.017, 0.011) * size, "paper")
	_box(at + Vector3.UP * 0.019 * size, Vector3(0.015, 0.004, 0.014) * size, "gold")
	_box(at - Vector3.UP * 0.019 * size, Vector3(0.014, 0.004, 0.014) * size, "wood")
	_segment(at + Vector3.UP * 0.024 * size, at + Vector3.UP * 0.059 * size, 0.0014, "wood")
	_segment(at - Vector3.UP * 0.024 * size, at - Vector3.UP * 0.045 * size, 0.0017, "flag")


func _box(at: Vector3, half: Vector3, key: String, pose := Basis.IDENTITY) -> void:
	var p: Array[Vector3] = []
	for v in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),
		Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)]:
		p.append(at + pose * (v * half))
	var shade: Color = _colors[key]
	for row in [[0,1,2,3],[5,4,7,6],[1,5,6,2],[4,0,3,7],[3,2,6,7],[4,5,1,0]]:
		_quad(key, p[row[0]], p[row[1]], p[row[2]], p[row[3]], shade)


func _segment(a: Vector3, b: Vector3, width: float, key: String) -> void:
	var v := b - a
	if v.length_squared() < 0.00000001:
		return
	var up := v.normalized()
	var side := up.cross(Vector3.FORWARD).normalized() if absf(up.z) < 0.95 else up.cross(Vector3.UP).normalized()
	_box((a + b) * 0.5, Vector3(width, v.length() * 0.5, width), key,
		Basis(side, up, side.cross(up).normalized()))


func _quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hue: Color) -> void:
	_tri(key, a, b, c, hue)
	_tri(key, a, c, d, hue)


func _tri(key: String, a: Vector3, b: Vector3, c: Vector3, hue: Color) -> void:
	if not _batches.has(key):
		var n := SurfaceTool.new()
		n.begin(Mesh.PRIMITIVE_TRIANGLES)
		n.set_smooth_group(-1)
		_batches[key] = n
	var st: SurfaceTool = _batches[key]
	for p in [a, b, c]:
		st.set_color(hue)
		st.add_vertex(p)
