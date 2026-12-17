class_name BeeCaveRockDetails
extends RefCounted
## Chamber dressing, with no collision or gameplay dependencies. Positions are parent-local.
## Optional wall_at(angle, height_fraction) returns a point on the actual inner wall.

const JOINTS := [
	[-2.95, 0.37, 0.50], [-2.24, 0.50, 0.69], [-1.52, 0.40, 0.61],
	[-0.72, 0.46, 0.64], [0.08, 0.40, 0.48], [0.66, 0.25, 0.43],
	[2.48, 0.34, 0.51], [2.94, 0.19, 0.29],
]
const LIP_SAMPLES := 8


static func add_to(parent: Node3D, center: Vector3, radius: float, light_layers: int,
		wall_at: Callable = Callable()) -> Node3D:
	var dressing := Node3D.new()
	dressing.name = "BeeCaveRockDetails"
	parent.add_child(dressing)
	if radius < 4.0:
		return dressing
	var rock := _surface()
	var wax := _surface()
	var caps := _surface()
	for i in range(JOINTS.size()):
		var angle: float = JOINTS[i][0]
		var width: float = JOINTS[i][1]
		var height: float = JOINTS[i][2]
		_add_seam(rock, center, radius, wall_at, angle, width, height, i)
		_add_seam(rock, center, radius, wall_at, angle - 0.07, width * 0.69, height - 0.18, i + 9)
		if i in [1, 3, 4, 6]:
			_add_wax(wax, center, radius, wall_at, angle, height, i)
		if i in [0, 2, 5, 7]:
			_mushroom_cluster(rock, caps, center, radius, wall_at, angle, height - 0.18, i)
	_finish(dressing, rock, "SlateSeamsAndShelves", light_layers, 0.93)
	_finish(dressing, wax, "HoneyAndWaxAtSeepJoints", light_layers, 0.37)
	_finish(dressing, caps, "SmallFungusCaps", light_layers, 0.68, Color(0.25, 0.39, 0.29), 0.15)
	return dressing


static func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _finish(parent: Node3D, st: SurfaceTool, label: String, layers: int, roughness: float,
		glow: Color = Color.BLACK, glow_energy: float = 0.0) -> void:
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	mesh.layers = maxi(1, layers)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = roughness
	if glow_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = glow_energy
	mesh.material_override = mat
	parent.add_child(mesh)


static func _radial(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


static func _at(center: Vector3, radius: float, wall_at: Callable,
		angle: float, height: float) -> Vector3:
	if wall_at.is_valid():
		return wall_at.call(angle, clampf(height, 0.0, 1.0))
	return center + _radial(angle) * radius + Vector3.UP * 12.0 * height


static func _add_seam(st: SurfaceTool, center: Vector3, radius: float, wall_at: Callable,
		angle: float, width: float, height: float, key: int) -> void:
	var lower := PackedVector3Array()
	var front := PackedVector3Array()
	var lip := PackedVector3Array()
	var upper := PackedVector3Array()
	var ext := radius * (0.061 + float(key % 4) * 0.007)
	for i in range(LIP_SAMPLES + 1):
		var t := float(i) / float(LIP_SAMPLES)
		var a := angle + (t - 0.5) * width
		var h := height + 0.042 * (t - 0.5) + 0.024 * sin(t * TAU + float(key))
		var profile := pow(sin(PI * t), 0.64)
		var radial := _radial(a)
		var p := _at(center, radius, wall_at, a, h)
		var upper_p := _at(center, radius, wall_at, a, h + 0.036 * profile)
		var lower_p := _at(center, radius, wall_at, a, h - 0.060 * profile)
		var project := profile * ext * (0.84 + 0.20 * cos(float(i) * 2.23 + float(key)))
		lower.append(lower_p + radial * 0.18)
		front.append(p - radial * project - Vector3.UP * (0.24 * profile))
		lip.append(p - radial * (project * 0.82) + Vector3.UP * (0.24 * profile))
		upper.append(upper_p + radial * 0.18)
	for i in range(LIP_SAMPLES):
		var noise := 0.5 + 0.5 * sin(float(i + 1) * 2.34 + float(key) * 1.77)
		var slate := Color(0.16, 0.15, 0.17).lerp(Color(0.32, 0.29, 0.28), noise)
		_quad(st, lower[i], front[i], lower[i + 1], front[i + 1], slate.darkened(0.39))
		_quad(st, front[i], lip[i], front[i + 1], lip[i + 1], slate)
		_quad(st, lip[i], upper[i], lip[i + 1], upper[i + 1], slate.lightened(0.12))


static func _add_wax(st: SurfaceTool, center: Vector3, radius: float, wall_at: Callable,
		angle: float, height: float, key: int) -> void:
	# Amber wet streaks and short wax drips terminate on the seam, never the aisle.
	for j in range(6):
		var a := angle + (float(j) - 2.5) * 0.029
		var p := _at(center, radius, wall_at, a, height - 0.012)
		var bold := (j + key) % 3 == 0
		var extent := radius * (0.048 if bold else 0.024)
		var root := p - _radial(a) * (radius * 0.042)
		var hue := Color(0.68, 0.36, 0.10) if bold else Color(0.45, 0.24, 0.074)
		_spindle(st, root, root - Vector3.UP * extent - _radial(a) * 0.18,
			radius * (0.009 if bold else 0.0055), hue, 5)
		if bold:
			var q := root + Vector3.UP * 0.34
			_spindle(st, q, q + _radial(a) * 0.90, 0.31, Color(0.55, 0.35, 0.12), 6)


static func _mushroom_cluster(stems: SurfaceTool, caps: SurfaceTool, center: Vector3, radius: float,
		wall_at: Callable, angle: float, height: float, key: int) -> void:
	for j in range(4):
		var a := angle + (float(j) - 1.5) * 0.022
		# These clusters are sprouting from shelves; they aren't on the walkable ground.
		var p := _at(center, radius, wall_at, a, height) - _radial(a) * radius * 0.041
		p.y += 0.18
		var h := 0.22 + 0.12 * float((j + key) % 4)
		var top := p + Vector3.UP * h - _radial(a) * (0.08 + h * 0.31)
		_spindle(stems, p, top, 0.040 + h * 0.045, Color(0.38, 0.30, 0.23), 5)
		_cap(caps, top, 0.12 + h * 0.29, 0.08 + h * 0.23)


static func _cap(st: SurfaceTool, center: Vector3, radius: float, height: float) -> void:
	var high := center + Vector3.UP * height
	var low := center - Vector3.UP * 0.032
	for i in range(7):
		var a := TAU * float(i) / 7.0
		var b := TAU * float(i + 1) / 7.0
		var p := center + _radial(a) * radius
		var q := center + _radial(b) * radius
		_triangle(st, high, p, q, Color(0.30, 0.48, 0.34).lightened(float(i % 3) * 0.04))
		_triangle(st, low, q, p, Color(0.17, 0.31, 0.27))


static func _spindle(st: SurfaceTool, top: Vector3, tip: Vector3, width: float, color: Color,
		segments: int) -> void:
	var axis := (tip - top).normalized()
	var right := axis.cross(Vector3.RIGHT).normalized()
	if right.length_squared() < 0.01:
		right = axis.cross(Vector3.FORWARD).normalized()
	var across := axis.cross(right)
	var mid := top.lerp(tip, 0.38)
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		var b := TAU * float(i + 1) / float(segments)
		var u := right * cos(a) + across * sin(a)
		var v := right * cos(b) + across * sin(b)
		_quad(st, top + u * width * 0.72, mid + u * width,
			top + v * width * 0.72, mid + v * width, color.lightened(float(i % 3) * 0.05))
		_triangle(st, mid + u * width, tip, mid + v * width, color.darkened(float(i % 3) * 0.06))


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(st, a, b, c, color)
	_triangle(st, c, b, d, color)


static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).length_squared() < 0.00000001:
		return
	for p: Vector3 in [a, b, c]:
		st.set_color(color)
		st.add_vertex(p)
