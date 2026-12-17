extends Node3D
class_name BearCrag
## A weather-carved bear and a hanging glacier. This distant landmark is visual only;
## HighMountain owns the playable summit, cave trigger and encounter.

const SIDE_COUNT := 32
var head := Vector3.ZERO
var _rock: Material
var _frost: StandardMaterial3D
var _cavity: StandardMaterial3D
var _ice: StandardMaterial3D
var _shade: StandardMaterial3D


func build(at: Vector3) -> BearCrag:
	name = "BearCrag"
	position = at
	_rock = Terrain.material()
	_frost = _finish(Color(0.75, 0.81, 0.86), 0.89)
	_ice = _finish(Color(0.42, 0.65, 0.76), 0.39)
	_shade = _finish(Color(0.18, 0.24, 0.28), 0.92)
	_cavity = _finish(Color(0.035, 0.074, 0.10), 0.91)
	_cavity.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Uneven ribs rise behind the carving so the mountain and head share one silhouette.
	_rib(Vector3(-34, 70, -18), Vector3(77, 101, 64), 0.4, _rock)
	_rib(Vector3(38, 90, -33), Vector3(72, 113, 65), 2.2, _rock)
	_rib(Vector3(-17, 151, -47), Vector3(56, 113, 57), 1.6, _rock)
	_rib(Vector3(15, 203, -54), Vector3(36, 93, 45), 2.9, _rock)
	_rib(Vector3(-9, 197, -29), Vector3(42, 51, 41), 3.1, _rock)
	head = Vector3(0.0, 180.0, 11.0)

	# The portal is modeled as banks and a recessed tunnel, not a black lump on the face.
	var mouth := head + Vector3(0, -29, 43)
	_mouth_shell(mouth)
	for side in [-1.0, 1.0]:
		var s: float = side
		var ear := _rib(head + Vector3(32 * s, 31, -4), Vector3(15, 17, 13), s * 2.6, _rock)
		ear.rotation.z = -s * 0.22
		var inset := _rib(head + Vector3(32 * s, 31, 6), Vector3(7.8, 9.0, 3.0), s, _shade)
		inset.rotation.z = -s * 0.23
		var cheek := _rib(head + Vector3(29 * s, -10, 25), Vector3(16, 27, 20), s * 4.4, _rock)
		cheek.rotation.z = s * 0.23
		var brow := _rib(head + Vector3(15 * s, 9.5, 32), Vector3(16, 7, 9), s * 2.9, _rock)
		brow.rotation.z = s * 0.14
		_rib(head + Vector3(16 * s, 4, 36), Vector3(6, 2.4, 3.5), s * 1.7, _shade)
		_rib(head + Vector3(7.7 * s, -8, 46), Vector3(14, 9.9 + s * 0.7, 15.5), s * 1.7, _rock)
	_rib(head + Vector3(0, 14, 14), Vector3(31, 26, 25), 2.0, _rock)
	_rib(head + Vector3(0, -1.5, 54), Vector3(11, 6.0, 6.6), 1.7, _shade)
	_rib(head + Vector3(-4.2, -1.2, 59), Vector3(3.1, 1.5, 1.2), 1.5, _cavity)
	_rib(head + Vector3(4.2, -1.2, 59), Vector3(3.1, 1.5, 1.2), 2.2, _cavity)

	# Irregular teeth kept mainly toward the sides, leaving a readable dark throat.
	for i in 9:
		var x := -16.8 + i * 4.2
		var curve := sqrt(maxf(0.0, 1.0 - pow(x / 20.0, 2.0)))
		var length := 3.6 + 4.2 * cos(i * 2.15) * cos(i * 2.15)
		if i == 1 or i == 7:
			length += 5.8
		_icicle(mouth + Vector3(x, 17.3 * curve - 1.2, 10.5 * curve + 1.0), length, 0.92 + length * 0.09, float(i))
	for i in 7:
		var x := -15.0 + i * 5.0
		var length := 3.2 + (1.0 + sin(i * 1.6)) * 2.3
		_icicle(mouth + Vector3(x, -20.0 + absf(x) * 0.30, 12.0 - absf(x) * 0.29), -length, 0.8, float(i) + 0.6)
	_glacier(mouth)
	return self


func _mouth_shell(center: Vector3) -> void:
	var rings: Array[PackedVector3Array] = []
	var dims := [Vector3(32, 31, -2), Vector3(25, 25, 9), Vector3(20, 22, 13),
		Vector3(18, 20, 7), Vector3(16, 18, 0), Vector3(15, 17, -5)]
	for ring in dims.size():
		var points := PackedVector3Array()
		var dims_r: Vector3 = dims[ring]
		for i in SIDE_COUNT:
			var a := TAU * float(i) / SIDE_COUNT
			var jag := 1.0 + 0.047 * sin(5.0 * a + 0.21 * ring) + 0.033 * cos(9.0 * a - 0.3 * ring)
			var px := cos(a) * dims_r.x * jag
			var py := sin(a) * dims_r.y * (1.10 if sin(a) < 0.0 else 0.85) * jag
			var depth := dims_r.z + 2.5 * cos(3.0 * a) + 1.2 * sin(a * 6.0)
			points.append(center + Vector3(px, py, depth))
		rings.append(points)
	for i in range(rings.size() - 1):
		var surf := SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in SIDE_COUNT:
			var n := (j + 1) % SIDE_COUNT
			_tri(surf, rings[i][j], rings[i + 1][j], rings[i + 1][n])
			_tri(surf, rings[i][j], rings[i + 1][n], rings[i][n])
		var mat: Material = [_rock, _rock, _ice, _shade, _cavity][i]
		_surface(surf, mat)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := rings.back() as PackedVector3Array
	for i in SIDE_COUNT:
		_tri(cap, back[i], center + Vector3(0, 0, -8), back[(i + 1) % SIDE_COUNT])
	_surface(cap, _cavity)


func _glacier(mouth: Vector3) -> void:
	# Glacial spill down the jaw: thin overlapping blue ribs, with a broken snow cap.
	for i in 12:
		var x := -31.0 + i * 5.5
		var drop := 11.0 + 25.0 * (0.5 + 0.5 * sin(i * 1.89)) * (1.0 - absf(x) / 42.0)
		var tip := mouth + Vector3(x, -18.0 - drop * 0.42 + absf(x) * 0.11, 17.0 - absf(x) * 0.23)
		_rib(tip, Vector3(4.6 + float(i % 3), drop * 0.61, 4.1), i * 0.91, _ice if i % 4 != 2 else _rock)
		if i % 3 != 1:
			_icicle(tip + Vector3(1.2, -drop * 0.36, 2.2), drop * 0.58, 1.8 + float(i % 3) * 0.61, float(i) + 0.8)
	for i in 7:
		var x := -22.5 + i * 7.5
		_rib(mouth + Vector3(x, -23.3 + absf(x) * 0.18, 17.3 - absf(x) * 0.31),
			Vector3(6.0, 4.4, 5.8), i * 0.81, _frost if i != 4 else _rock)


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
