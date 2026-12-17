extends Node3D
## Weathered ledge beds on the two exposed Honey Bog wings. They emerge from
## the existing cliff at selected strata heights; there are no extra colliders.

var bed_count := 0
var _terrain: Terrain
var _stone := SurfaceTool.new()


func build(terrain: Terrain) -> Node3D:
	name = "HoneyBogCliffShelves"
	_terrain = terrain
	_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stone.set_smooth_group(-1)
	# [z center, elevation, frontage, maximum projection]. The left wall
	# has a tighter world margin; only project inward toward the visible rock face.
	for row in [
		Vector4(-96, 12, 11, 3.8), Vector4(-106, 24, 14, 3.1), Vector4(-118, 5, 15, 3.9),
		Vector4(-128, 18, 16, 4.15), Vector4(-140, 32, 13, 3.7), Vector4(-148, 7, 14, 3.45),
		Vector4(-104, -8, 12, 2.9), Vector4(-119, -11, 13, 3.05), Vector4(-137, -5, 15, 2.8),
		Vector4(-112, 44, 17, 3.1), Vector4(-131, 50, 20, 4.75), Vector4(-150, 51, 17, 4.05),
		Vector4(-111, 15, 20, 4.5), Vector4(-132, 29, 22, 4.75), Vector4(-142, 0, 21, 4.6)]:
		_shelf(row, true)
	for row in [
		Vector4(-173, 12, 11, 4.2), Vector4(-183, 8, 15, 3.4), Vector4(-183, 27, 14, 4.6),
		Vector4(-197, 0, 15, 3.0), Vector4(-201, 16, 18, 4.4), Vector4(-197, 41, 16, 4.0),
		Vector4(-214, 29, 17, 5.0), Vector4(-222, 46, 13, 4.4), Vector4(-175, 45, 13, 4.9),
		Vector4(-209, 38, 20, 5.4), Vector4(-187, 52, 15, 5.4), Vector4(-198, 56, 17, 4.9)]:
		_shelf(row, false)
	if bed_count > 0:
		_stone.generate_normals()
		var mesh := MeshInstance3D.new()
		mesh.name = "LayeredRockShelves"
		mesh.mesh = _stone.commit()
		# Preserve the shared stone and snow look. Modest local snow bounce
		# keeps the cuts readable even on the west wall in full shade.
		var finish := Terrain.material().duplicate() as ShaderMaterial
		var shader := Shader.new()
		var stock := finish.shader.code
		var end := stock.rfind("}")
		shader.code = stock.insert(end, "\n\tfloat west_bounce = 1.0 - smoothstep(-208.0, -199.0, wpos.x); EMISSION = ALBEDO * mix(0.055, 0.31, west_bounce);\n")
		finish.shader = shader
		# Shader parameter overrides survive a ShaderMaterial duplicate, but
		# rebind the painted set explicitly when replacing its shader.
		for key in ["rock_tex", "snow_tex", "rock_normal", "snow_normal", "painted", "has_rock_normal", "has_snow_normal"]:
			finish.set_shader_parameter(key, Terrain.material().get_shader_parameter(key))
		mesh.material_override = finish
		add_child(mesh)
	return self


func _wall_x(z: float, y: float, west: bool) -> float:
	# Walk from the visible side to the wall, so we dress the first
	# intersection, not a hidden ridge behind it.
	var x := -205.0 if west else -109.0
	var inc := -0.62 if west else 0.95
	var prev := _terrain.ground_y(x, z)
	if prev >= y:
		return INF
	for k in (24 if west else 60):
		var nx := x + inc
		if nx < -219.35 or nx > -56.0:
			break
		var here := _terrain.ground_y(nx, z)
		if here >= y:
			var slope := (here - prev) / absf(inc)
			if slope < 0.92:
				return INF
			return lerpf(x, nx, clampf((y - prev) / maxf(here - prev, 0.001), 0.0, 1.0))
		x = nx
		prev = here
	return INF


func _shelf(row: Vector4, west: bool) -> void:
	var sections: Array[PackedVector3Array] = []
	var sign_x := 1.0 if west else -1.0
	var side := Vector3.RIGHT * sign_x
	var z0 := row.x
	var y0 := row.y
	var broad := row.z
	var project := row.w
	const COUNT := 9
	for i in COUNT:
		var u := float(i) / (COUNT - 1)
		var z := z0 + (u - 0.5) * broad
		var y := y0 + sin(z * 0.38 + y0 * 0.147) * 1.55 + (z-z0) * (0.17 if west else -0.18)
		var face := _wall_x(z, y, west)
		var heel := _wall_x(z, y - 6.5, west)
		if not is_finite(heel):
			heel = _wall_x(z, y - 4.2, west)
		var top := _wall_x(z, y + 1.65, west)
		if not is_finite(face) or not is_finite(heel) or not is_finite(top):
			sections.append(PackedVector3Array())
			continue
		var taper := pow(sin(PI * u), 0.62) * (0.85 + 0.19 * sin(z * 1.15 + y0 * 0.20))
		var cap := face + sign_x * (project * taper * 1.17 - 0.28)
		var edge := face + sign_x * (project * taper * 0.90 - 0.15)
		var cut := 0.22 + 0.22 * sin(i * 2.8 + z0)
		sections.append(PackedVector3Array([
			Vector3(maxf(-219.9, heel - sign_x * 0.99), y - 6.7, z),
			Vector3(lerpf(heel, face, 0.52) + sign_x * project * taper * 0.44, y - 4.55 + cut, z),
			Vector3(edge, y - 2.35 + cut, z), Vector3(cap, y - 0.36 + cut, z),
			Vector3(lerpf(cap, top, 0.26), y + 0.37 + cut * 0.48, z),
			Vector3(maxf(-219.9, top - sign_x * 1.30), y + 1.65, z)
		]))
	var has_face := false
	for i in COUNT - 1:
		var a := sections[i]
		var b := sections[i + 1]
		if a.is_empty() or b.is_empty():
			continue
		for j in range(5):
			var outside := side if j <= 2 else Vector3.UP + side * 0.24
			_tri(a[j], a[j+1], b[j], outside)
			_tri(a[j+1], b[j+1], b[j], outside)
		has_face = true
	if has_face:
		bed_count += 1


func _tri(a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	_stone.add_vertex(a)
	if (b-a).cross(c-a).dot(outward) > 0.0:
		_stone.add_vertex(c)
		_stone.add_vertex(b)
	else:
		_stone.add_vertex(b)
		_stone.add_vertex(c)

