extends Node3D
## Non-solid harbor fitting. "at" is the foot of the post in parent's coordinates.
## The mouth of the arm faces +X; rotate the returned fitting at the berth if needed.

const SOUND := preload("res://assets/sfx/bell_1.ogg")
const HEMP := Color(0.45, 0.28, 0.13)
const LIGHT_HEMP := Color(0.66, 0.46, 0.26)
const OAK := Color(0.25, 0.14, 0.075)
const IRON := Color(0.23, 0.24, 0.22)
const BRASS := Color(0.70, 0.43, 0.15)
const LIP := Color(0.86, 0.62, 0.29)
static var _material: StandardMaterial3D
static var _frame: ArrayMesh
static var _hanger_meshes: Array[ArrayMesh] = []
static var _next_jingle := 0.0
var _hangs: Array[Node3D] = []
var _sound: AudioStreamPlayer3D
var _phase := 0.0
var _timer := 0.0
var _remaining := 12.0
var _gusting := false
var _wind := Vector3.ZERO


static func attach(parent: Node3D, at: Vector3, seed_offset: int) -> Node3D:
	var fitting := new()
	fitting.name = "BerthRopesAndChimes"
	fitting.position = at
	fitting._phase = float(posmod(seed_offset * 71, 127)) * 0.049
	fitting._remaining += fitting._phase * 2.7
	fitting._build()
	parent.add_child(fitting, true)
	return fitting


func _build() -> void:
	if _frame == null:
		_build_meshes()
	_mesh(self, _frame)
	for i in 3:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.29 + 0.36 * i, 3.43 - 0.035 * i, 0.0)
		add_child(pivot)
		_hangs.append(pivot)
		_mesh(pivot, _hanger_meshes[i])
	_sound = AudioStreamPlayer3D.new()
	_sound.position = Vector3(0.82, 2.8, 0.0)
	_sound.stream = SOUND
	_sound.volume_db = -23.0
	_sound.max_distance = 19.0
	_sound.unit_size = 2.8
	_sound.max_polyphony = 1
	add_child(_sound)


func _process(dt: float) -> void:
	var t: float = Wind.t
	_timer += dt
	if _timer >= 0.16:
		var elapsed := _timer
		_timer = 0.0
		var at: Vector3 = Wind.at(global_position)
		_wind = _wind.lerp(global_basis.inverse() * at, 1.0 - exp(-2.5 * elapsed))
		_remaining -= elapsed
		var gusting: bool = Wind.gust > (0.51 + 0.035 * sin(_phase))
		if gusting and not _gusting and _remaining <= 0.0 and t >= _next_jingle and _someone_near():
			_sound.pitch_scale = 0.92 + 0.22 * (0.5 + 0.5 * sin(t + _phase))
			_sound.play()
			_next_jingle = t + 29.0
			_remaining = 32.0 + 9.0 * (0.5 + 0.5 * cos(t + _phase))
		_gusting = gusting
	for i in _hangs.size():
		var swing := minf(_wind.length() * 0.018, 0.13)
		var phase := t * (2.28 + 0.19 * i) + _phase + 1.7 * i
		_hangs[i].rotation.x = clampf(-_wind.z * 0.017 + swing * sin(phase), -0.20, 0.20)
		_hangs[i].rotation.z = clampf(_wind.x * 0.017 + swing * cos(phase * 1.12), -0.20, 0.20)


func _someone_near() -> bool:
	# Uses both real Pets, not a root-viewport camera (which is absent in split screen).
	for player in get_tree().get_nodes_in_group("pet"):
		if player is Node3D and player.global_position.distance_squared_to(global_position) < 18.0 * 18.0:
			return true
	return false


static func _mesh(parent: Node3D, mesh: Mesh) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)


static func _build_meshes() -> void:
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.76
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, [Vector3(0,-0.08,0),Vector3(0,3.61,0)], 0.102, OAK, 5)
	_tube(st, [Vector3(-0.26,3.48,0),Vector3(1.19,3.48,0)], 0.083, OAK, 5)
	_tube(st, [Vector3(0.005,2.86,0),Vector3(0.64,3.48,0)], 0.058, OAK, 4)
	for y: float in [0.25, 2.38, 3.42]:
		_tube(st, [Vector3(0,y,0),Vector3(0,y+0.10,0)], 0.112, IRON, 5)
	# Two loose oval turns, wrapped on a low visible cleat, plus a turned-down end.
	_tube(st, [Vector3(-0.19,1.09,0.08),Vector3(0.19,1.09,0.08)], 0.065, OAK, 5)
	var coil: Array[Vector3] = []
	for j in 23:
		var angle := float(j)*TAU/10.0
		coil.append(Vector3(0.19*sin(angle),0.74+0.31*cos(angle),0.135+0.004*j))
	coil.append(Vector3(0.18,0.67,0.23))
	coil.append(Vector3(0.24,0.32,0.20))
	coil.append(Vector3(0.18,0.22,0.18))
	_tube(st, coil, 0.027, HEMP, 5)
	for i in 3:
		var wrap: Array[Vector3] = []
		for j in 8:
			var angle := float(j)*TAU/6.0
			wrap.append(Vector3(0.26+0.36*i+0.012*j, 3.48+0.098*cos(angle),0.098*sin(angle)))
		_tube(st, wrap, 0.022, LIGHT_HEMP, 5)
	_frame = _finish(st)
	for i in 3:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var length := [0.37, 0.63, 0.47][i] as float
		_tube(st, [Vector3.ZERO,Vector3(0.017,-length*0.38,0.02),Vector3(-0.014,-length,0)], 0.027, HEMP, 5)
		if i == 1:
			_tube(st, [Vector3(-0.014,-length,0),Vector3(0.040,-length-0.19,0.041),Vector3(0.095,-length-0.20,0.045),Vector3(0.11,-length-0.085,0.01),Vector3(0.01,-length+0.01,0)], 0.025, LIGHT_HEMP, 5)
		else:
			_bell(st, Vector3(-0.014,-length,0), 1.0 if i==0 else 0.91)
		_hanger_meshes.append(_finish(st))


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.set_material(_material)
	st.index()
	return st.commit()


static func _tube(st: SurfaceTool, points: Array[Vector3], radius: float, color: Color, sides: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in points.size():
		var dir := (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var u := dir.cross(Vector3.BACK if absf(dir.z)<0.99 else Vector3.UP).normalized()
		var v := dir.cross(u)
		var ring := PackedVector3Array()
		for j in sides:
			var angle := float(j)*TAU/sides
			ring.append(points[i]+radius*(u*cos(angle)+v*sin(angle)))
		rings.append(ring)
	for i in points.size()-1:
		for j in sides:
			var k := (j+1)%sides
			_quad(st, rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][k],color)
	# End-caps also hide cut ends on the main wood beam.
	for j in sides:
		var k := (j+1)%sides
		_tri(st, points[0],rings[0][j],rings[0][k],color)
		_tri(st, points[-1],rings[-1][k],rings[-1][j],color)


static func _bell(st: SurfaceTool, at: Vector3, scale_by: float) -> void:
	# Exterior flare, rolled lip, recessed interior; bronze clapper reads separately.
	var profile: Array[Vector2] = [Vector2(0.026,0.00),Vector2(0.067,-0.044),Vector2(0.085,-0.128),
		Vector2(0.137,-0.189),Vector2(0.144,-0.211),Vector2(0.112,-0.210),Vector2(0.062,-0.107),Vector2(0.008,-0.068)]
	for i in profile.size()-1:
		for j in 10:
			var a := j*TAU/10.0
			var b := (j+1)*TAU/10.0
			var p := profile[i]*scale_by
			var q := profile[i+1]*scale_by
			var u := Vector3(cos(a),0,sin(a))
			var v := Vector3(cos(b),0,sin(b))
			_quad(st,at+v*p.x+Vector3.UP*p.y,at+u*p.x+Vector3.UP*p.y,
				at+u*q.x+Vector3.UP*q.y,at+v*q.x+Vector3.UP*q.y,
				LIP if i==3 or i==4 else (BRASS if i<4 else IRON))
	_tube(st,[at+Vector3.DOWN*0.09,at+Vector3.DOWN*0.23,at+Vector3.DOWN*0.252],0.027,IRON,6)


static func _quad(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	_tri(st,a,b,c,color)
	_tri(st,a,c,d,color)


static func _tri(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	for p: Vector3 in [a,b,c]:
		st.set_color(color)
		st.add_vertex(p)
