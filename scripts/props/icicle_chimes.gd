extends StaticBody3D
## Icicles on a beam, each with a note of its own. Butt one and it rings; charge one and it's gone, and grows back in its own time. Somebody's put a sign up asking you not to.
##   CHIMES.new().build(from, to, count)      the two ends of the beam (in the parent's metres); +Z of it is the side you play it from
## Played from the longest to the shortest without a wrong one, it says so ([signal tune]).

signal tune(who: Node3D)
const STEPS := [0, 2, 4, 7, 9, 12, 14, 16, 19]      # a scale nothing sounds wrong in
const ROOT := 392.0
const BACK := 26.0                        # seconds till one's grown back
var many := 7
var ice: Array[Node3D] = []
var long := PackedFloat32Array()
var gone := PackedFloat32Array()          # how much of it there is: 1 all of it
var rung := 0
var next := 0                             # how far somebody's got with the tune
var _swing := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _last := -9.0
var _notes := {}


func build(from: Vector3, to: Vector3, count := 7) -> Node3D:
	name = "IcicleChimes"; many = count; var way := to - from; var span := way.length(); position = from; var x := way.normalized(); var z := x.cross(Vector3.UP).normalized(); basis = Basis(x, z.cross(x), z)
	var made: Node3D = load("res://scripts/buildings/building_maker.gd").own("icicle frame %.2f %d" % [span, count], {"style": "dock", "seed": 3, "place": {"snow": 0.8, "cold": 0.9}}, _frame.bind(span, basis.inverse() * Vector3.UP), 60.0); add_child(made)
	for i in count:
		var n := Node3D.new(); n.position = Vector3(span * (i + 0.75) / (count + 0.5), -0.11, 0.0); add_child(n); ice.append(n); long.append(lerpf(1.28, 0.46, float(i) / (count - 1))); gone.append(1.0); _swing.append(0.0); _speed.append(0.0)
		var m := MeshInstance3D.new(); m.mesh = _icicle(i, long[i]); m.material_override = load("res://scripts/world/falls_place.gd").ice(); m.visibility_range_end = 60.0; n.add_child(m); n.basis = basis.inverse()
		var c := CollisionShape3D.new(); var b := BoxShape3D.new(); var down := maxf(long[i], 1.28) - 0.05; b.size = Vector3(0.26, down + 0.1, 0.26); c.shape = b; c.position = n.position - Vector3.UP * (down * 0.5); add_child(c)      # (as far down as a goat's horns come, the short ones too)
	set_physics_process(false); return self


static func _frame(s, r: RandomNumberGenerator, _look, p, span: float, up: Vector3) -> void:
	for x in [0.0, span]:
		var foot := Vector3(x, 0, 0) - up * 2.35; s.tube(PackedVector3Array([foot - up * 0.5, foot + up * 1.2, Vector3(x, 0, 0) + up * 0.24]), PackedFloat32Array([0.12, 0.105, 0.09]), "bark", 9); for k in 6: s.solid(Vector3(0.24, 0.52, 0.24), Vector3(x, 0, 0) - up * (0.45 * k - 0.05))      # (straight up and down, though the beam isn't)
		s.tube(PackedVector3Array([Vector3(x, 0, 0) - up * 0.75, Vector3(x + (0.62 if x < 0.1 else -0.62), -0.06, 0)]), 0.05, "bark", 6)
		var coil := PackedVector3Array(); for k in 24: var a := k * 0.9; coil.append(Vector3(x, 0, 0) + Vector3(cos(a) * 0.125, (k % 12 - 6) * 0.016, sin(a) * 0.125))
		s.tube(coil, 0.013, "rope", 4)
	s.tube(PackedVector3Array([Vector3(-0.42, 0, 0), Vector3(span * 0.5, r.randf_range(-0.03, 0.02), 0), Vector3(span + 0.42, 0, 0)]), PackedFloat32Array([0.085, 0.10, 0.08]), "bark", 9)
	if p.snow > 0.05: s.cushion(Vector2(span * 0.94, 0.20), Vector3(span * 0.5, 0.08, 0), 0.12)


## One of them: ribbed, a bit crooked, drawn out to a drop. (It starts up inside the beam.)
static func _icicle(which: int, tall: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 14; var round_ := 10; var n := FastNoiseLite.new(); n.seed = which * 13 + 4; n.frequency = 1.6
	for j in rows + 1:
		var t := float(j) / rows; var wide := lerpf(0.105, 0.012, pow(t, 0.80)) * (1.0 + 0.16 * sin(t * 26.0 + which)); var mid := Vector3(n.get_noise_2d(t * 1.4, 0.0), 0, n.get_noise_2d(t * 1.4, 9.0)) * 0.07 * t
		for i in round_ + 1: var a := TAU * i / round_; st.set_color(Color(0.0, 1.0, 0.35 + 0.3 * t, 0.7)); st.set_uv(Vector2(float(i) / round_, t)); st.set_uv2(Vector2.ZERO); st.add_vertex(mid + Vector3(cos(a) * wide, 0.10 - t * (tall + 0.10), sin(a) * wide))
	for j in rows: for i in round_: var a := j * (round_ + 1) + i; for k in [a, a + round_ + 1, a + 1, a + 1, a + round_ + 1, a + round_ + 2]: st.add_index(k)
	st.generate_normals(); st.generate_tangents(); return st.commit()


# ---------------------------------------------------------------- hit

func smash(_charged := false) -> bool: return false
func smash_at(charged: bool, where: Vector3, normal: Vector3) -> bool: strike(_nearest(where), -normal, charged); return not charged
func get_hit(dir: Vector3, hard := 1.0, who: Node = null) -> void: strike(_nearest((who as Node3D).global_position if who is Node3D else global_position), dir, hard > 1.2)
func shake() -> void:
	if _now() - _last < 0.3: return
	var best: Node3D = _player(); if best: strike(_nearest(best.global_position), global_position - best.global_position, false, 0.5)


func _now() -> float: return Time.get_ticks_msec() / 1000.0
func _player() -> Node3D:
	var best: Node3D = null; var far := 5.0
	for p in get_tree().get_nodes_in_group("pet"): var d := 9.0; for n in ice: d = minf(d, p.global_position.distance_to(n.global_position)); if d < far and not p.get("roster_dormant"): far = d; best = p
	return best
func _nearest(where: Vector3) -> int:
	var best := 0; var least := INF; for i in many: var d := ice[i].global_position - where; var far := Vector2(d.x, d.z).length(); if far < least: least = far; best = i
	return best


func strike(i: int, way: Vector3, hard: bool, loud := 1.0) -> void:
	if _now() - _last < 0.12: return
	_last = _now(); set_physics_process(true); var sfx := get_node_or_null("/root/Sfx"); var at := ice[i].global_position - Vector3.UP * long[i] * 0.5
	if gone[i] < 0.6: if sfx: sfx.play("snow_step", at, -8.0, 1.6); return
	rung += 1; _speed[i] += 3.2 * loud * (1.0 if way.dot(global_basis.z) >= 0.0 else -1.0)
	if sfx:
		if not _notes.has(i): _notes[i] = Synth.chime(ROOT * pow(2.0, STEPS[i % STEPS.size()] / 12.0), 2.2)
		sfx.play_stream(_notes[i], at, -4.0 + linear_to_db(loud), 1.0)
	var bits = load("res://scripts/effects/bits.gd").of(self)
	for k in (22 if hard else 5): bits.throw(at + Vector3(randf_range(-0.08, 0.08), randf_range(-0.5, 0.5) * long[i], randf_range(-0.08, 0.08)), way.normalized() * randf_range(0.2, 2.4 if hard else 0.7) + Vector3(randf_range(-0.8, 0.8), randf_range(0.0, 1.6), randf_range(-0.8, 0.8)), Vector3.ONE * randf_range(0.02, 0.09 if hard else 0.035), Color(0.80, 0.92, 0.98), "snow")
	if hard: gone[i] = 0.0; if sfx: sfx.play("ice_shatter", at, -9.0, 1.7)
	next = next + 1 if i == next else (1 if i == 0 else 0)
	if next >= many: next = 0; tune.emit(_player())


func _physics_process(dt: float) -> void:
	var busy := false
	for i in many:
		if gone[i] < 1.0: gone[i] = minf(gone[i] + dt / BACK, 1.0); busy = true
		_speed[i] += (-46.0 * _swing[i] - 1.5 * _speed[i]) * dt; _swing[i] += _speed[i] * dt; busy = busy or absf(_swing[i]) + absf(_speed[i]) > 0.004
		var k := smoothstep(0.0, 1.0, gone[i]); ice[i].basis = basis.inverse() * Basis(basis.x, _swing[i] * 0.5) * Basis.from_scale(Vector3(maxf(sqrt(k), 0.02), maxf(k, 0.02), maxf(sqrt(k), 0.02)))
	if not busy: set_physics_process(false)
