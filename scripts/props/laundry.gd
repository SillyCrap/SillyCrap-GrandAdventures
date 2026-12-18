extends Node3D
class_name Laundry
## Pinned, wind-driven sheets with a cheap distance-constraint solver.
## One skinned draw per line; no per-frame mesh uploads or soft-body contacts.

const CLOTH = preload("res://scripts/props/woven_cloth.gdshader")
const COLS := 4
const ROWS := 6
const PER := COLS * ROWS
const NEAR_STEP := 1.0 / 30.0
const FAR_STEP := 1.0 / 12.0
const MAX_DISTANCE := 96.0
const PALETTE := [Color(0.58, 0.14, 0.12), Color(0.13, 0.28, 0.55), Color(0.87, 0.77, 0.59),
	Color(0.23, 0.42, 0.33), Color(0.74, 0.50, 0.12)]
static var _fabric: ShaderMaterial

var a := Vector3.ZERO
var b := Vector3.ZERO
var started := false
var cloths: Array[Dictionary] = []
var _along := Vector3.RIGHT
var _normal := Vector3.BACK
var _rest: PackedVector3Array
var _positions: PackedVector3Array
var _previous: PackedVector3Array
var _constraint_ends: PackedInt32Array
var _constraint_lengths: PackedFloat32Array
var _pin_modes: PackedByteArray
var _accumulator := 0.0
var _wind_clock := 0.0
var _lod_clock := 0.0
var _step_seconds := NEAR_STEP
var _sleeping := false
var _rig: Skeleton3D
var _wind: Node
var simulated_steps := 0


func build(from: Vector3, to: Vector3, count := 4) -> Laundry:
	a = from
	b = to
	_along = Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	if _along.length_squared() < 0.01:
		_along = Vector3.RIGHT
	_normal = _along.cross(Vector3.DOWN).normalized()
	_add_hardware()
	var sz := clampi(count, 0, 7) * PER
	_rest.resize(sz)
	_positions.resize(sz)
	_previous.resize(sz)
	_rig = Skeleton3D.new()
	_rig.name = "ClothRibbons"
	add_child(_rig)
	for k in clampi(count, 0, 7):
		var t := (k + 0.6) / (count + 0.2)
		var at := a.lerp(b, t) - Vector3(0.0, 0.035, 0.0)
		# Preserve the original width/height draws and row locations.
		var w := randf_range(0.6, 0.95)
		var h := randf_range(0.7, 1.1)
		_add_panel(k, at, w, h)
	if sz > 0:
		_bind_panels()
	return self


func _add_hardware() -> void:
	var rope := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 7
	cm.rings = 1
	cm.top_radius = 0.013
	cm.bottom_radius = 0.013
	cm.height = a.distance_to(b)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.60, 0.50, 0.35)
	cm.material = rmat
	rope.mesh = cm
	add_child(rope)
	rope.position = (a + b) * 0.5
	rope.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	for side in [a, b]:
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.radial_segments = 9
		pm.rings = 1
		pm.top_radius = 0.06
		pm.bottom_radius = 0.08
		pm.height = side.y
		pm.material = Mats.wood()
		post.mesh = pm
		post.position = Vector3(side.x, side.y * 0.5, side.z)
		add_child(post)


func _add_panel(k: int, at: Vector3, w: float, h: float) -> void:
	cloths.append({"first": k * PER, "width": w, "height": h, "center": at})
	for y in ROWS:
		for x in COLS:
			var u := float(x) / float(COLS - 1)
			var v := float(y) / float(ROWS - 1)
			var idx := k * PER + y * COLS + x
			var drape := sin(u * TAU * 1.35 + k * 0.72) * 0.044 * v
			var hem := sin(u * PI) * 0.022 * v * v
			var p := at + _along * ((u - 0.5) * w) - Vector3.UP * (v * h + hem) + _normal * drape
			_rest[idx] = p
			_positions[idx] = p
			_previous[idx] = p
			_rig.add_bone("panel_%d_%d_%d" % [k, x, y])
			_rig.set_bone_rest(idx, Transform3D(Basis.IDENTITY, p))
			_rig.set_bone_pose_position(idx, p)
	for y in ROWS:
		for x in COLS:
			var i := k * PER + y * COLS + x
			if x + 1 < COLS: _stitch(i, i + 1)
			if y + 1 < ROWS: _stitch(i, i + COLS)
			if x + 1 < COLS and y + 1 < ROWS:
				_stitch(i, i + COLS + 1)
				_stitch(i + 1, i + COLS)
			if y + 2 < ROWS: _stitch(i, i + 2 * COLS, 0.33)
			if x + 2 < COLS: _stitch(i, i + 2, 0.42)
	for u in [0.09, 0.91]:
		var peg := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(0.033, 0.12, 0.041)
		cube.material = Mats.wood()
		peg.mesh = cube
		peg.basis = Basis(_along, Vector3.UP, _along.cross(Vector3.UP))
		peg.position = at + _along * ((u - 0.5) * w) + Vector3.UP * 0.015
		add_child(peg)


func _stitch(i: int, j: int, strength := 1.0) -> void:
	var pin_i := i % PER < COLS
	var pin_j := j % PER < COLS
	if pin_i and pin_j:
		return
	_pin_modes.append((1 if pin_i else 0) | (2 if pin_j else 0))
	_constraint_ends.append(i)
	_constraint_ends.append(j)
	_constraint_lengths.append(_rest[i].distance_to(_rest[j]))
	_constraint_lengths.append(strength)


func _bind_panels() -> void:
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in cloths.size():
		for y in range(ROWS - 1):
			for x in range(COLS - 1):
				var i := y * COLS + x
				for n in [i, i + 1, i + COLS, i + 1, i + COLS + 1, i + COLS]:
					var u := float(n % COLS) / float(COLS - 1)
					var v := floorf(float(n) / float(COLS)) / float(ROWS - 1)
					var idx: int = k * PER + n
					surf.set_uv(Vector2(u, v))
					surf.set_color(PALETTE[k % PALETTE.size()])
					surf.set_normal(_normal)
					surf.set_bones(PackedInt32Array([idx, 0, 0, 0]))
					surf.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
					surf.add_vertex(_rest[idx])
	surf.index()
	if _fabric == null:
		_fabric = ShaderMaterial.new()
		_fabric.shader = CLOTH
	surf.set_material(_fabric)
	var visual := MeshInstance3D.new()
	visual.name = "WovenPanels"
	visual.mesh = surf.commit()
	visual.skin = _rig.create_skin_from_rest_transforms()
	visual.custom_aabb = visual.mesh.get_aabb().grow(1.4)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	visual.skeleton = visual.get_path_to(_rig)


func _ready() -> void:
	started = not cloths.is_empty()
	# Don't put every nearby line's constraint pass on the same frame.
	var center := to_global((a + b) * 0.5)
	var stamp := hash(Vector2i(roundi(center.x * 4.0), roundi(center.z * 4.0)))
	_accumulator = float(stamp % 11) * NEAR_STEP / 11.0
	_wind = get_node_or_null("/root/Wind")


func _physics_process(dt: float) -> void:
	if not started:
		return
	_lod_clock -= dt
	if _lod_clock <= 0.0:
		_update_budget()
		_lod_clock = 0.34
	if _sleeping:
		return
	_accumulator = minf(_accumulator + dt, _step_seconds * 2.0)
	if _accumulator < _step_seconds:
		return
	_accumulator -= _step_seconds
	var w: Vector3 = _wind.at(to_global((a + b) * 0.5)) if is_instance_valid(_wind) else Vector3.ZERO
	_advance(_step_seconds, global_basis.orthonormalized().inverse() * w)
	_update_pose()


func _update_budget() -> void:
	var center := to_global((a + b) * 0.5)
	var closest := INF
	# All local players count. A remote player cannot wake up a local cloth
	# system, and a second nearby camera never sees it switched off.
	for player in get_tree().get_nodes_in_group("pet"):
		if is_instance_valid(player) and player.is_visible_in_tree() and not player.get("puppet"):
			closest = minf(closest, center.distance_squared_to(player.global_position))
	var camera := get_viewport().get_camera_3d()
	if camera:
		closest = minf(closest, center.distance_squared_to(camera.global_position))
	_sleeping = closest > MAX_DISTANCE * MAX_DISTANCE and not is_inf(closest)
	var next := NEAR_STEP if closest < 34.0 * 34.0 else FAR_STEP
	if not is_equal_approx(next, _step_seconds):
		_previous = _positions.duplicate()
	_step_seconds = next


func _advance(dt: float, drift: Vector3) -> void:
	simulated_steps += 1
	_wind_clock += dt
	drift = drift.limit_length(12.0)
	var broad := _normal * drift.dot(_normal) * 1.13
	var slide := _along * drift.dot(_along) * 0.25
	for idx in _positions.size():
		if idx % PER < COLS:
			_positions[idx] = _rest[idx]
			continue
		var p := _positions[idx]
		var depth := floorf(float(idx % PER) / float(COLS)) / float(ROWS - 1)
		var phase := 0.21 * float(idx) - _wind_clock * 4.6
		var wave := sin(phase) * (0.6 + drift.length() * 0.27) * depth
		var wind_push := broad + slide + _normal * wave
		var acc := Vector3.DOWN * 8.7 + wind_push
		var vel := (p - _previous[idx]) * exp(-4.6 * dt)
		_previous[idx] = p
		_positions[idx] = p + vel.limit_length(dt * 2.4) + acc * dt * dt
	var points := _positions
	var ends := _constraint_ends
	var settings := _constraint_lengths
	var modes := _pin_modes
	for it in 4:
		for c in modes.size():
			var pair := c * 2
			var i := ends[pair]
			var j := ends[pair + 1]
			var dv := points[j] - points[i]
			var length := dv.length()
			if length < 0.00001: continue
			var fix := dv * ((length - settings[pair]) / length) * settings[pair + 1]
			match modes[c]:
				1: points[j] -= fix
				2: points[i] += fix
				_:
					points[i] += fix * 0.5
					points[j] -= fix * 0.5
	_positions = points


func _update_pose() -> void:
	for i in _positions.size():
		var k := i % PER
		var col := k % COLS
		var row := floori(float(k) / float(COLS))
		var right := _positions[i + (1 if col < COLS - 1 else 0)] - _positions[i - (1 if col > 0 else 0)]
		var down := _positions[i + (COLS if row < ROWS - 1 else 0)] - _positions[i - (COLS if row > 0 else 0)]
		_rig.set_bone_pose_position(i, _positions[i])
		var normal := right.cross(down).normalized()
		if normal.length_squared() > 0.5:
			_rig.set_bone_pose_rotation(i, Quaternion(_normal, normal))


func billow() -> float:
	var most := 0.0
	for i in _positions.size():
		most = maxf(most, absf((_positions[i] - _rest[i]).dot(_normal)))
	return most
