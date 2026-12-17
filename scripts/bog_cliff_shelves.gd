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
	# Broad columns have inset heels and thick shoulders; they visually
	# support the smaller snow shelves rather than leaving thin strips.
	for rib in [Vector4(-101.0,-5.0,25.0,6.75), Vector4(-112.5,4.0,30.0,7.25),
		Vector4(-123.5,-9.0,18.0,7.45), Vector4(-133.0,17.0,42.0,6.75),
		Vector4(-146.0,-3.0,24.0,7.3), Vector4(-153.0,24.0,46.0,6.95)]:
		_rib(rib, true)
	for rib in [Vector4(-181.0,8.0,23.0,5.25), Vector4(-195.5,13.0,30.0,6.65),
		Vector4(-207.0,17.0,34.0,6.10), Vector4(-216.0,33.0,49.0,5.2)]:
		_rib(rib, false)
	if bed_count > 0:
		_stone.generate_normals()
		var mesh := MeshInstance3D.new()
		mesh.name = "LayeredRockShelves"
		mesh.mesh = _stone.commit()
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Preserve the shared stone and snow look. Modest local snow bounce
		# keeps the cuts readable even on the west wall in full shade.
		var finish := Terrain.material().duplicate() as ShaderMaterial
		var shader := Shader.new()
		var stock := finish.shader.code
		var end := stock.rfind("}")
		shader.code = stock.insert(end, "\n\tfloat west_bounce = 1.0 - smoothstep(-208.0, -198.0, wpos.x); float room = mix(0.64, 1.0, clamp(wnorm.y + 0.32, 0.0, 1.0)); vec3 reflected = vec3(0.048, 0.058, 0.076) * room; EMISSION = mix(ALBEDO * 0.060, reflected * (0.52 + ALBEDO.g * 0.65), west_bounce);\n")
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
	var project := row.w * (1.28 if y0 > 0.0 else 1.0)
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


func _rib(row: Vector4, west: bool) -> void:
	var rings: Array[PackedVector3Array] = []
	var side := 1.0 if west else -1.0
	var rim := [Vector2(-0.47,-0.67), Vector2(0.23,-0.99), Vector2(0.68,-0.64),
		Vector2(1.0,-0.21), Vector2(0.81,0.53), Vector2(0.38,0.94),
		Vector2(-0.30,0.82), Vector2(-0.61,0.12)]
	var profile := [Vector2(0.32,0.0),Vector2(0.83,0.12),Vector2(1.0,0.35),
		Vector2(0.84,0.56),Vector2(0.87,0.62),Vector2(0.61,0.83),Vector2(0.38,1.0)]
	for i in profile.size():
		var v: Vector2 = profile[i]
		var y := lerpf(row.y, row.z, v.y)
		var z := row.x + v.y * (2.5 * sin(row.x * 0.22)) + sin(v.y * 4.4) * 0.90
		var face := _wall_x(z, y, west)
		var slice := PackedVector3Array()
		if not is_finite(face):
			rings.append(slice)
			continue
		for k in rim.size():
			var unit: Vector2 = rim[k]
			var noise := 0.90 + sin(row.x * 0.73 + i * 6.4 + k * 3.2) * 0.186
			var projection := unit.x * row.w * v.x * noise - 0.86
			var height_jitter := 1.12 * sin(k * 2.7 + i * 1.15 + row.x)
			slice.append(Vector3(maxf(-219.9, face + projection * side), y + height_jitter,
				z + unit.y * row.w * v.x * 0.76 * noise))
		rings.append(slice)
	var drawn := false
	for i in rings.size()-1:
		var bottom := rings[i]
		var top := rings[i+1]
		if bottom.is_empty() or top.is_empty() or absf(bottom[1].x - top[1].x) > 5.85:
			continue
		for k in rim.size():
			var next := (k+1) % rim.size()
			var u: Vector2 = rim[k] + rim[next]
			var out := Vector3(u.x*side,0.0,u.y)
			_tri(bottom[k],top[k],bottom[next],out)
			_tri(bottom[next],top[k],top[next],out)
		drawn = true
	if drawn:
		for i in rings.size():
			var end := rings[i]
			if end.is_empty():
				continue
			var last := i == rings.size()-1 or rings[i+1].is_empty()
			if last:
				var center := Vector3.ZERO
				for p in end:
					center += p
				center /= float(end.size())
				center.y += 1.0
				for j in end.size():
					_tri(center,end[j],end[(j+1)%end.size()],Vector3.UP)
		bed_count += 1


func _tri(a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	_stone.add_vertex(a)
	if (b-a).cross(c-a).dot(outward) > 0.0:
		_stone.add_vertex(c)
		_stone.add_vertex(b)
	else:
		_stone.add_vertex(b)
		_stone.add_vertex(c)

