extends RefCounted
## Render skin only: the Court script owns the complete walkable ribbon, its
## width and the honey checks. These meshes cannot add collision or move a lantern.

const TIMBER := Color(0.82, 0.70, 0.54)
const REPAIR := Color(0.98, 0.89, 0.71)
const SOAKED := Color(0.60, 0.49, 0.39)
const ROPE := Color(0.92, 0.84, 0.69)
static var _board_finish: StandardMaterial3D
static var _iron_finish: StandardMaterial3D


static func build(parent: Node3D, route: PackedVector3Array, half: float) -> void:
	var boards := _surface()
	var ropes := _surface()
	var pins := _surface()
	var posts := PackedVector3Array()
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var start_side := _side(route, i)
		var end_side := _side(route, i + 1)
		var forward := (b - a).normalized()
		var lateral := -(start_side + end_side).normalized()
		var axes := Basis(lateral, forward.cross(lateral), forward).orthonormalized()
		var span := a.distance_to(b)
		var count := maxi(1, ceili(span / 0.36))
		for j in count:
			var key := i * 11 + j * 23
			var mid := a.lerp(b, (float(j) + 0.5) / count)
			# The deck edge still follows the continuous collision ribbon. Variation is in
			# overhang, saw line, bevel and camber (a couple of cm), never missing boards.
			_plank(boards, mid - axes.y * 0.011, axes, half, span / count, key)
			if (key % 4 == 0 or key % 7 == 3):
				var end := -1.0 if key % 2 == 0 else 1.0
				var peg := mid + axes.x * (half - 0.18) * end + axes.y * 0.016
				_bar(pins, peg, peg + axes.y * 0.027, 0.045, 0.045, Color(0.60, 0.47, 0.37))
			if j == 0 and i % 3 == 1:
				var x := (half - 0.07) * (1.0 if i % 2 == 0 else -1.0)
				var patch := mid + axes.x * x + axes.y * 0.017
				_bar(boards, patch - axes.z * 0.28, patch + axes.z * 0.39, 0.17, 0.045, REPAIR)
				_bar(pins, patch - axes.z * 0.21, patch - axes.z * 0.21 + axes.y * 0.038, 0.043, 0.043, Color(0.62, 0.49, 0.35))
				_bar(pins, patch + axes.z * 0.32, patch + axes.z * 0.32 + axes.y * 0.038, 0.043, 0.043, Color(0.62, 0.49, 0.35))
		if i % 2 == 0 or i == route.size() - 2:
			var foot := a + start_side * (half + _range(i * 17, -0.035, 0.072))
			var rail := foot + Vector3.UP * _range(i * 14 + 9, 0.65, 0.88) + start_side * _range(i * 37, -0.055, 0.12)
			var base := foot - Vector3.UP * _range(i * 6 + 1, 0.47, 0.66)
			_bar(boards, base, rail + Vector3.UP * 0.09, _range(i + 27, 0.095, 0.16), 0.14, SOAKED if i % 3 else TIMBER)
			posts.append(rail)
			_knot(ropes, rail, 0.10 if i % 4 == 0 else 0.088, i)
			if i % 4 == 0:
				_bar(boards, foot - Vector3.UP * 0.48, foot - start_side * _range(i+9, 0.62, 1.05) - Vector3.UP * 0.12,
					0.105, 0.145, TIMBER)
		# Neither stringer is a straight, flush trim band. Short scarf joints overlap
		# below the plank lip and intermittent bracing reads clearly from the court.
		for side in [-1.0, 1.0]:
			var q := float(side)
			var from := a + start_side * (half - _range(i + 21, 0.17, 0.31)) * q - Vector3.UP * _range(i * 2, 0.13, 0.21)
			var to := b + end_side * (half - _range(i + 22, 0.17, 0.31)) * q - Vector3.UP * _range(i * 4, 0.13, 0.23)
			_bar(boards, from - forward * 0.055, to + forward * _range(i+7, 0.03, 0.13), _range(i+13, 0.13, 0.20), _range(i+19, 0.20, 0.27), SOAKED)
		if i % 3 == 1:
			var beam_at := a - Vector3.UP * 0.24
			_bar(boards, beam_at - start_side * (half + _range(i,0.09,0.26)), beam_at + start_side * (half + _range(i+5,0.17,0.34)),
				0.18, 0.17, TIMBER)
		# The last span is a short gangway above the shell. It bears on
		# the landing and the outer trestle, not on posts through the turtle.
		if i % 6 == 2 and (a.x > 6.8 or a.z > 9.0):
			var deck := a - Vector3.UP * 0.36
			var ground := Vector3(a.x + start_side.x * 0.48, -0.32, a.z + start_side.z * 0.48)
			_bar(boards, ground, deck + start_side * (half - 0.24), 0.19, 0.22, SOAKED)
			if deck.y > 0.8:
				var offset := Vector3(a.x, -0.31, a.z) - start_side * 0.52 - forward * 0.44
				_bar(boards, offset, deck - start_side * 0.88, 0.12, 0.16, TIMBER)
	for i in posts.size() - 1:
		var a := posts[i]
		var b := posts[i + 1]
		var mid := (a+b)*0.5
		if mid.z < -9.4 and mid.x > 2.1 and mid.x < 5.8:
			continue # opening onto the rear lookout spur
		var sag := _range(i * 79 + 6, 0.09, 0.25)
		var previous := a
		for j in range(1, 7):
			var t := float(j) / 6.0
			var next := a.lerp(b, t) - Vector3.UP * (4.0 * sag * t * (1.0 - t))
			_stick(ropes, previous, next, 0.029, 6, ROPE)
			previous = next
		if i % 5 != 3: # intermittent lower line patched in after the original
			var s := Vector3.DOWN * _range(i+19, 0.28, 0.38)
			_stick(ropes, a + s, (a + b) * 0.5 + s * 1.23, 0.018, 5, ROPE.darkened(0.1))
			_stick(ropes, (a + b) * 0.5 + s * 1.23, b + s, 0.018, 5, ROPE.darkened(0.1))
	_finish(parent, boards, _timber_finish(), "SalvagedPlanksAndBraces")
	var hemp := Mats.fiber_finish(true).duplicate() as StandardMaterial3D
	hemp.vertex_color_use_as_albedo = true
	hemp.normal_scale = 0.83
	_finish(parent, ropes, hemp, "SaggingHandlinesAndLashings")
	_finish(parent, pins, _pin_finish(), "OldSquarePins")


static func _side(route: PackedVector3Array, i: int) -> Vector3:
	var v := route[mini(route.size()-1, i+1)] - route[maxi(0, i-1)]
	v.y = 0.0
	return v.normalized().cross(Vector3.UP)


static func _range(seed: int, a: float, b: float) -> float:
	return lerpf(a, b, fposmod(sin(float(seed) * 19.381 + 0.91) * 4767.132, 1.0))


static func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _finish(parent: Node3D, st: SurfaceTool, mat: Material, label: String) -> void:
	st.set_material(mat)
	st.generate_tangents()
	var n := MeshInstance3D.new()
	n.name = label
	n.mesh = st.commit()
	parent.add_child(n)


static func _quad(st: SurfaceTool, p: PackedVector3Array, uv: PackedVector2Array, tint: Color) -> void:
	for tri in [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]:
		var n := (p[tri.z] - p[tri.x]).cross(p[tri.y] - p[tri.x]).normalized()
		for i in [tri.x, tri.y, tri.z]:
			st.set_normal(n)
			st.set_uv(uv[i])
			st.set_color(tint)
			st.add_vertex(p[i])


static func _plank(st: SurfaceTool, mid: Vector3, axes: Basis, half: float, spacing: float, key: int) -> void:
	var bow := _range(key + 101, -0.034, 0.036)
	var z0 := -spacing * 0.5 + _range(key+2, 0.009, 0.024)
	var z1 := spacing * 0.5 - _range(key+3, 0.006, 0.023)
	var left := -half - _range(key,0.007,0.16)
	var right := half + _range(key+37,0.007,0.16)
	var depth := _range(key + 2, 0.095, 0.17)
	var split := _range(key + 6, 0.035, 0.19)
	var splinter := _range(key * 3 + 19, 0.018, 0.081)
	var tone := SOAKED if key % 9 <= 1 else REPAIR if key % 7 <= 1 else TIMBER
	tone = tone.lerp(Color(0.68,0.59,0.47), _range(key+73,0.0,0.27))
	var edges: Array[Vector2] = [Vector2(left,split), Vector2(left+split,0.009),
		Vector2(-half * 0.43,0.0),Vector2(half * 0.31,0.0),Vector2(right-split,splinter),Vector2(right,split*0.88)]
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var fp := PackedVector2Array()
	var bp := PackedVector2Array()
	var grain := _range(key+11,0.0,0.91)
	for i in edges.size():
		var profile := edges[i]
		var cut := minf(profile.y, spacing * 0.32)
		var v := _range(i+key+29,-0.026,0.017) + bow * sin(float(i)*0.65)
		var end_dip := -0.019 if i == 0 or i == edges.size()-1 else 0.0
		var how := _range(i * 3 + key + 16,-0.013,0.013)
		front.append(mid + axes * Vector3(profile.x, v + end_dip, z0 + cut + how))
		back.append(mid + axes * Vector3(profile.x, v + end_dip * 0.8, z1 - cut + how))
		fp.append(Vector2(grain + (z0 + cut + how) * 0.91, profile.x * 0.34 + grain * 1.7))
		bp.append(Vector2(grain + (z1 - cut + how) * 0.91, profile.x * 0.34 + grain * 1.7))
	var drop := Vector3.UP * depth
	for i in edges.size() - 1:
		var j := i+1
		var dark_ends := 0.16 if i == 0 or j == edges.size()-1 else 0.0
		var damp_tread := 0.14 * _range(key + i * 5, 0.20, 1.0) if i in [1,2,3] else 0.0
		_quad(st, PackedVector3Array([front[i],front[j],back[j],back[i]]), PackedVector2Array([fp[i],fp[j],bp[j],bp[i]]), tone.darkened(dark_ends + damp_tread))
		var uv0 := Vector2(0.0, fp[i].y); var uv1 := Vector2(0.0,fp[j].y)
		var uv2 := uv1 + Vector2(depth * 1.3, 0); var uv3 := uv0 + Vector2(depth * 1.3,0)
		_quad(st, PackedVector3Array([front[j],front[i],front[i]-drop,front[j]-drop]), PackedVector2Array([uv1,uv0,uv3,uv2]), tone.darkened(0.12))
		_quad(st, PackedVector3Array([back[i],back[j],back[j]-drop,back[i]-drop]), PackedVector2Array([uv0,uv1,uv2,uv3]), tone.darkened(0.12))
		_quad(st, PackedVector3Array([back[i]-drop,back[j]-drop,front[j]-drop,front[i]-drop]), PackedVector2Array([bp[i],bp[j],fp[j],fp[i]]), tone.darkened(0.18))
	var last := edges.size()-1
	var end_uv := PackedVector2Array([Vector2(0,0),Vector2(0.61,0),Vector2(0.61,0.27),Vector2(0,0.27)])
	_quad(st, PackedVector3Array([front[0],back[0],back[0]-drop,front[0]-drop]),end_uv,tone.darkened(0.20))
	_quad(st, PackedVector3Array([back[last],front[last],front[last]-drop,back[last]-drop]),end_uv,tone.darkened(0.20))


static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, width: float, depth: float, tint: Color) -> void:
	if a.distance_squared_to(b) < 0.001:
		return
	var axis := (b - a).normalized()
	var n := axis.cross(Vector3.RIGHT if absf(axis.dot(Vector3.UP)) > 0.94 else Vector3.UP).normalized()
	var t := axis.cross(n)
	var corners := PackedVector3Array([n*width*0.5+t*depth*0.5,-n*width*0.5+t*depth*0.5,
		-n*width*0.5-t*depth*0.5,n*width*0.5-t*depth*0.5])
	var beam_length := a.distance_to(b)
	for i in 4:
		var j := (i+1)%4
		_quad(st,PackedVector3Array([a+corners[i],b+corners[i],b+corners[j],a+corners[j]]),
			PackedVector2Array([Vector2(0,0),Vector2(0,beam_length*0.46),Vector2(width,beam_length*0.46),Vector2(width,0)]),tint)
	var uv := PackedVector2Array([Vector2(0,0),Vector2(0,0.19),Vector2(0.21,0.19),Vector2(0.21,0)])
	_quad(st,PackedVector3Array([a+corners[0],a+corners[1],a+corners[2],a+corners[3]]),uv,tint.darkened(0.10))
	_quad(st,PackedVector3Array([b+corners[3],b+corners[2],b+corners[1],b+corners[0]]),uv,tint.darkened(0.10))


static func _stick(st: SurfaceTool, a: Vector3, b: Vector3, r: float, sides: int, tint: Color) -> void:
	var axis := (b - a).normalized()
	var n := axis.cross(Vector3.RIGHT if absf(axis.y) > 0.95 else Vector3.UP).normalized()
	var tangent := axis.cross(n)
	var beam_length := a.distance_to(b)
	for i in sides:
		var t := float(i)/sides
		var t1 := float(i+1)/sides
		var offset := (n*cos(t*TAU)+tangent*sin(t*TAU))*r
		var next := (n*cos(t1*TAU)+tangent*sin(t1*TAU))*r
		_quad(st,PackedVector3Array([a+offset,b+offset,b+next,a+next]),
			PackedVector2Array([Vector2(t,0),Vector2(t,beam_length*2.8),Vector2(t1,beam_length*2.8),Vector2(t1,0)]),tint)


static func _knot(st: SurfaceTool, pos: Vector3, radius: float, id: int) -> void:
	var last := pos + Vector3(radius, -0.060, 0)
	for j in range(1,20):
		var t := float(j) / 19.0
		var ang := t * TAU * 2.45
		var p := pos + Vector3(cos(ang) * radius,t * 0.121 - 0.060,sin(ang) * radius)
		_stick(st,last,p,0.020,5,ROPE)
		last = p
	_stick(st,last,last + Vector3(_range(id, -0.085, 0.085), -0.14, 0.12),0.019,5,ROPE)


static func _timber_finish() -> StandardMaterial3D:
	if _board_finish != null:
		return _board_finish
	const W := 96
	const H := 144
	var height := Image.create(W,H,false,Image.FORMAT_RGBA8)
	var pigment := Image.create(W,H,false,Image.FORMAT_RGB8)
	var fiber := FastNoiseLite.new()
	fiber.seed = 219
	fiber.frequency = 0.59
	fiber.fractal_type = FastNoiseLite.FRACTAL_FBM
	fiber.fractal_octaves = 3
	for j in H:
		var v := float(j) / H * TAU
		for i in W:
			var u := float(i) / W * TAU
			var wobble := fiber.get_noise_3d(cos(v)*1.65, sin(v)*1.65, cos(u)*2.7) * 0.21
			var gouge := fiber.get_noise_3d(cos(u+wobble)*20.0, sin(u+wobble)*20.0, sin(v)*1.9)
			var grain := fiber.get_noise_3d(cos(u+wobble)*55.0, sin(u+wobble)*55.0, cos(v)*2.6)
			var stain := fiber.get_noise_3d(cos(u)*4.6, sin(u)*4.6, sin(v)*5.3)
			var crack := smoothstep(0.37, 0.74, gouge + grain * 0.17)
			var relief := clampf(0.57 - 0.39*crack + 0.12*grain + 0.08*gouge, 0.0, 1.0)
			height.set_pixel(i,j,Color(relief,relief,relief))
			var color := Color(0.59,0.48,0.38).lerp(Color(0.85,0.75,0.58),0.54 + 0.45*stain + grain*0.11)
			pigment.set_pixel(i,j,color.darkened(clampf(crack*0.29+maxf(0.0,-stain)*0.19,0.0,0.53)))
	height.bump_map_to_normal_map(5.3)
	height.generate_mipmaps(true)
	pigment.generate_mipmaps()
	_board_finish = StandardMaterial3D.new()
	_board_finish.albedo_texture = ImageTexture.create_from_image(pigment)
	_board_finish.vertex_color_use_as_albedo = true
	_board_finish.vertex_color_is_srgb = true
	_board_finish.normal_enabled = true
	_board_finish.normal_texture = ImageTexture.create_from_image(height)
	_board_finish.normal_scale = 0.83
	_board_finish.roughness = 0.92
	_board_finish.metallic_specular = 0.21
	_board_finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _board_finish


static func _pin_finish() -> StandardMaterial3D:
	if _iron_finish == null:
		_iron_finish = StandardMaterial3D.new()
		_iron_finish.vertex_color_use_as_albedo = true
		_iron_finish.roughness = 0.83
		_iron_finish.metallic = 0.43
	return _iron_finish
