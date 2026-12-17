extends Node3D
class_name BearCrag
## A weather-carved bear and a hanging glacier. This distant landmark is visual only;
## HighMountain owns the playable summit, cave trigger and encounter.

const SIDE_COUNT := 48
var head := Vector3.ZERO
var _rock: Material
var _frost: StandardMaterial3D
var _cavity: StandardMaterial3D
var _ice: StandardMaterial3D
var _shade: StandardMaterial3D
static var _summit_material: ShaderMaterial


func build(at: Vector3) -> BearCrag:
	name = "BearCrag"
	position = at
	_rock = _summit_stone()
	_frost = _finish(Color(0.75, 0.81, 0.86), 0.89)
	_ice = _finish(Color(0.50, 0.65, 0.76), 0.63)
	_shade = _finish(Color(0.22, 0.25, 0.29), 0.96)
	_cavity = _finish(Color(0.035, 0.074, 0.10), 0.91)
	_cavity.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Large connected cliff shoulders with a sharp central alpine summit, not separate boulders.
	_ridge(Vector3(-7, 22, -44), 325.0, 103.0, 86.0, 1.2, _rock)
	_ridge(Vector3(-42, 25, -16), 209.0, 61.0, 62.0, 2.6, _rock)
	_ridge(Vector3(56, 29, -42), 246.0, 65.0, 69.0, 4.9, _rock)
	_ridge(Vector3(-39, 103, -65), 138.0, 40.0, 42.0, 1.9, _rock)
	_ridge(Vector3(36, 112, -69), 119.0, 44.0, 37.0, 1.0, _rock)
	_ridge(Vector3(-42, 96, -7), 107.0, 23.0, 32.0, 4.5, _rock)
	_ridge(Vector3(38, 91, -2), 127.0, 29.0, 31.0, 6.2, _rock)
	head = Vector3(0.0, 177.0, 18.0)

	# The facial planes share one triangulated surface, with an opening cut into it.
	var mouth := head + Vector3(0, -29, 0)
	var rim := _face(mouth)
	_mouth_shell(mouth, rim)
	for side in [-1.0, 1.0]:
		var s: float = side
		var ear := _rib(head + Vector3(31 * s, 31 - s * 3, 5), Vector3(14, 12, 15), s * 2.6, _rock)
		ear.rotation.z = -s * 0.36
		var inset := _rib(head + Vector3(33 * s, 34.0 - s * 3, 14), Vector3(6.1, 5.1, 2.2), s, _shade)
		inset.rotation.z = -s * 0.36
		var eye_x := 17.1 * s
		var eye_y := 11.7 + s * 0.9
		var eye := _rib(head + Vector3(eye_x, eye_y, _face_depth(eye_x, eye_y) + 0.5),
			Vector3(5.6, 1.56, 1.7), s * 1.7, _shade)
		eye.rotation.z = s * 0.17
	var nose := head + Vector3(0, 0.1, _face_depth(0.0, 0.1) + 0.95)
	_rib(nose, Vector3(9.8, 5.0, 4.6), 1.7, _shade)
	_rib(nose + Vector3(-4.0, -0.6, 4.06), Vector3(2.7, 1.42, 0.78), 1.5, _cavity)
	_rib(nose + Vector3(4.0, -0.6, 4.06), Vector3(2.7, 1.42, 0.78), 2.2, _cavity)

	# Irregular teeth kept mainly toward the sides, leaving a readable dark throat.
	for i in 9:
		var x := -16.0 + i * 4.0
		var curve := sqrt(maxf(0.0, 1.0 - pow(x / 18.0, 2.0)))
		var length := 3.6 + 4.2 * cos(i * 2.15) * cos(i * 2.15)
		if i == 1 or i == 7:
			length += 5.8
		var y := 16.2 * curve - 1.35
		_icicle(mouth + Vector3(x, y, _face_depth(x, y - 29.0) - 0.43), length * 1.08, 0.75 + length * 0.075, float(i))
	for i in 7:
		var x := -13.8 + i * 4.6
		var length := 3.2 + (1.0 + sin(i * 1.6)) * 2.3
		var y := -24.8 + absf(x) * 0.35
		_icicle(mouth + Vector3(x, y, _face_depth(x, y - 29.0) - 0.16), -length, 0.78, float(i) + 0.6)
	_glacier(mouth)
	return self


static func _face_depth(x: float, y: float) -> float:
	var cheek := 8.0 * exp(-pow((absf(x) - 26.0) / 11.0, 2.0) - pow((y + 7.0) / 23.0, 2.0))
	var bridge := 16.6 * exp(-pow(x / 16.8, 2.0) - pow((y + 1.5) / 14.8, 2.0))
	var lip := 21.0 * exp(-pow((absf(x) - 8.2) / 18.0, 2.0) - pow((y + 14.0) / 12.9, 2.0))
	var brow := 6.1 * exp(-pow((absf(x) - 17.0) / 12.5, 2.0) - pow((y - 17.0) / 5.0, 2.0))
	var eye := 7.5 * exp(-pow((absf(x) - 16.5) / 7.3, 2.0) - pow((y - 11.5) / 4.7, 2.0))
	var broad_cut := sin(x * 0.194 + y * 0.295 + sin(x * 0.075) * 2.1)
	var chips := sin(x * 0.67 - y * 0.31) * cos(y * 0.398 + x * 0.15)
	var rock := (smoothstep(-0.43, 0.43, broad_cut) - 0.50) * 4.4 + chips * 1.0
	return 21.0 + cheek + bridge + lip + brow - eye + rock - 0.0033 * x * x


func _face(mouth: Vector3) -> PackedVector3Array:
	var rings: Array[PackedVector3Array] = []
	const STEPS := 18
	for band in STEPS + 1:
		var t := float(band) / STEPS
		var layer := PackedVector3Array()
		for i in SIDE_COUNT:
			var a := TAU * float(i) / SIDE_COUNT
			var sy := sin(a)
			var sx := cos(a)
			var rough := sin(5.0 * a + t * 6.0) * 0.75 + cos(11.0 * a - 3.1 * t) * 0.56
			var x := sx * (lerpf(18.7, 48.0, t) + rough)
			var top := lerpf(18.6, 49.0, t)
			var bottom := lerpf(25.3, 48.4, t)
			var y := sy * ((top if sy >= 0.0 else bottom) + rough) + 29.0 * t
			var z := _face_depth(x, y - 29.0) + rough * 0.63 - 13.6 * pow(t, 2.6)
			layer.append(mouth + Vector3(x, y, z))
		rings.append(layer)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS:
		for j in SIDE_COUNT:
			var n := (j + 1) % SIDE_COUNT
			_tri(st, rings[i + 1][j], rings[i][j], rings[i][n])
			_tri(st, rings[i + 1][j], rings[i][n], rings[i + 1][n])
	_surface(st, _rock)
	return rings[0]


func _mouth_shell(mouth: Vector3, rim: PackedVector3Array) -> void:
	var rings: Array[PackedVector3Array] = [rim]
	for band in range(1, 4):
		var layer := PackedVector3Array()
		for i in SIDE_COUNT:
			var rel := rim[i] - mouth
			var t := float(band) / 3.0
			var a := TAU * float(i) / SIDE_COUNT
			layer.append(mouth + Vector3(rel.x * (1.0 - t * 0.10), rel.y * (1.0 - t * 0.13),
				lerpf(rel.z - 0.2, 16.0 + 1.3 * sin(a * 3.0), t)))
		rings.append(layer)
	for i in rings.size() - 1:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in SIDE_COUNT:
			var n := (j + 1) % SIDE_COUNT
			_tri(st, rings[i][j], rings[i + 1][j], rings[i + 1][n])
			_tri(st, rings[i][j], rings[i + 1][n], rings[i][n])
		_surface(st, _ice if i == 0 else (_shade if i == 1 else _cavity))
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back: PackedVector3Array = rings.back()
	for i in SIDE_COUNT:
		_tri(cap, back[i], mouth + Vector3(0, 0, 13.0), back[(i + 1) % SIDE_COUNT])
	_surface(cap, _cavity)


func _glacier(mouth: Vector3) -> void:
	# Narrow, irregular ice sheets follow the cliff below the mouth instead of a row of bubbles.
	for i in 15:
		var x := -31.0 + i * 4.5
		var lip_y := -27.0 + absf(x) * 0.25
		var depth := _face_depth(x, lip_y - 29.0) + 1.0
		var strand := 11.0 + 23.0 * pow(0.5 + 0.5 * sin(i * 2.07 + 0.4), 1.4)
		var ridge := _ridge(mouth + Vector3(x * 1.13, lip_y - strand, depth - 0.4), strand + 3.0,
			3.2 + float(i % 3) * 0.75, 3.9, i * 1.51, _ice if i % 4 != 2 else _rock)
		ridge.rotation.z = sin(i * 1.37) * 0.15
		if i % 3 == 1:
			_icicle(mouth + Vector3(x, lip_y - 1.2, depth + 2.8), strand * 0.95, 1.9, i * 0.61)
	for i in 5:
		var x := -27.0 + i * 13.5
		var y := -28.0 + absf(x) * 0.29
		_rib(mouth + Vector3(x, y, _face_depth(x, y - 29.0) + 2.0), Vector3(6, 2, 3),
			i * 0.83, _frost)


func _ridge(at: Vector3, height: float, width: float, depth: float, seed: float, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 15
	const R := 12
	var rings: Array[PackedVector3Array] = []
	for j in R + 1:
		var u := float(j) / R
		var layer := PackedVector3Array()
		var taper := pow(1.0 - u, 0.69) * (0.96 + 0.12 * sin(5.1 * u + seed))
		for i in N:
			var a := TAU * i / N
			var cracked := sin(a * 4.0 + seed + 1.8 * sin(u * 2.7))
			var edge := 1.0 + 0.29 * cracked + 0.135 * cos(a * 7.0 + seed + u * 6.9)
			var fracture := sin((i + 1.0) * 1.91 + seed) * 0.095 * sin(u * 10.3)
			layer.append(Vector3((cos(a) * taper * edge + 0.18 * u * sin(seed + u * 2.1)) * width,
				(u + fracture * sin(PI * u)) * height, (sin(a) * taper * edge - 0.30 * u) * depth))
		rings.append(layer)
	for j in R:
		for i in N:
			var n := (i + 1) % N
			_tri(st, rings[j][i], rings[j + 1][n], rings[j + 1][i])
			if j < R - 1:
				_tri(st, rings[j][i], rings[j][n], rings[j + 1][n])
	var instance := _surface(st, material)
	instance.position = at
	return instance


func _icicle(at: Vector3, length: float, radius: float, seed: float) -> void:
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := at + Vector3(sin(seed * 2.7) * radius * 0.75, -length, cos(seed * 1.6) * radius * 0.48)
	for j in 6:
		var a := TAU * float(j) / 6.0
		var b := TAU * float(j + 1) / 6.0
		var base_a := at + Vector3(cos(a), 0, sin(a)) * radius
		var base_b := at + Vector3(cos(b), 0, sin(b)) * radius
		var mid_a := base_a.lerp(tip, 0.48) + Vector3(sin(seed + a), 0, cos(seed + a)) * radius * 0.16
		var mid_b := base_b.lerp(tip, 0.48) + Vector3(sin(seed + b), 0, cos(seed + b)) * radius * 0.16
		if length > 0.0:
			_tri(surf, base_a, mid_a, mid_b)
			_tri(surf, base_a, mid_b, base_b)
			_tri(surf, mid_a, tip, mid_b)
		else:
			_tri(surf, base_a, mid_b, mid_a)
			_tri(surf, base_a, base_b, mid_b)
			_tri(surf, mid_a, mid_b, tip)
	_surface(surf, _ice)


func _rib(at: Vector3, radii: Vector3, seed: float, mat: Material) -> MeshInstance3D:
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 11
	const SIDES := 19
	for j in RINGS:
		for i in SIDES:
			var a := _point(j, i, RINGS, SIDES, seed) * radii
			var b := _point(j + 1, i, RINGS, SIDES, seed) * radii
			var c := _point(j + 1, i + 1, RINGS, SIDES, seed) * radii
			var d := _point(j, i + 1, RINGS, SIDES, seed) * radii
			if j < RINGS - 1:
				_tri(surf, a, c, b)
			if j > 0:
				_tri(surf, a, d, c)
	var instance := _surface(surf, mat)
	instance.position = at
	return instance


static func _point(j: int, i: int, rings: int, sides: int, seed: float) -> Vector3:
	var elevation := -PI * 0.5 + PI * float(j) / float(rings)
	var a := TAU * float(i) / float(sides)
	var flat := cos(elevation)
	var ridges := 1.0 + (0.077 * sin(a * 5.0 + 0.95 * seed + j * 0.59) +
		0.044 * cos(a * 8.0 + j * 0.92 + seed)) * flat
	var lean := 0.13 * sin(seed + elevation * 2.2) * sin(elevation)
	return Vector3(cos(a) * flat * ridges + lean, sin(elevation), sin(a) * flat * ridges)


static func _tri(surf: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surf.add_vertex(a)
	surf.add_vertex(b)
	surf.add_vertex(c)


func _surface(surf: SurfaceTool, mat: Material) -> MeshInstance3D:
	surf.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surf.commit()
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


static func _finish(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _summit_stone() -> ShaderMaterial:
	if _summit_material != null:
		return _summit_material
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float hash2(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
	mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
vec3 stone(vec3 p, vec3 w) {
	return texture(stone_tex,p.zy).rgb*w.x + texture(stone_tex,p.xz).rgb*w.y + texture(stone_tex,p.xy).rgb*w.z;
}
void fragment() {
	vec3 n=normalize(wn);
	vec3 w=pow(abs(n), vec3(5.0));
	w/=max(0.001,w.x+w.y+w.z);
	vec2 seam=vec2(wp.x-wp.z*0.46,wp.y+wp.x*0.17);
	float erode=value2(seam*0.052)*0.66+value2(seam*0.168)*0.34;
	float ash=value2(wp.xz*0.034+wp.y*0.072);
	float packed=smoothstep(0.58,0.82,n.y + (ash-0.48)*0.40);
	float frost=smoothstep(0.84,0.97,erode + max(n.y,0.0)*0.2) * 0.28;
	float fissure=1.0-smoothstep(0.025,0.102,abs(fract(seam.y*0.18+value2(seam*0.11)*1.7)-0.43));
	vec3 albedo=stone(wp*0.21,w);
	float luma = dot(albedo,vec3(0.2126,0.7152,0.0722));
	vec3 slate=mix(vec3(0.24,0.29,0.33), vec3(0.57,0.63,0.67), erode);
	slate *= mix(0.77,1.19,luma);
	slate *= 1.0-fissure*0.35;
	vec3 snow=vec3(0.85,0.90,0.96) * mix(0.90,1.08,texture(snow_tex,wp.xz*0.11).r);
	ALBEDO=mix(slate,snow,max(packed,frost));
	ROUGHNESS=mix(0.84,0.98,packed);
	SPECULAR=0.23;
}
"""
	_summit_material = ShaderMaterial.new()
	_summit_material.shader = shader
	_summit_material.set_shader_parameter("stone_tex", Mats.painted("rock"))
	_summit_material.set_shader_parameter("snow_tex", Mats.painted("snow"))
	return _summit_material
