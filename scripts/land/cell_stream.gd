extends Node3D
## Experimental one-way publication of actual baked terrain cells.
## No production caller. A world adapter must explicitly opt in and own
## adjacent terrain providers, decoration, route/seat pins and save state.
## This shares the exact mesh references, material and SKIN.show() path.
## It does not decode a whole .res more cheaply or unload a resident cell.

const SKIN := preload("res://scripts/land/skin.gd")
const OPT_IN := "--experimental-baked-cell-stream"
enum CellState { MISSING, ATTACHED, READY, FAILED, PREPARED }

var _entries: Dictionary = {}
var _generation := ""
var _material: Material
var _side := 0.0


# A generation identifies one exact prepared bake (including any runtime cuts).
# Explicit grid_keys are preferred from a future bake manifest. Existing bakes
# compact out empty cells, so fallback uses a spatial AABB + stable ordinal
# qualified by generation, NOT a guessed grid coordinate.
func configure(generation: String, cells: Array, material: Material, side: float,
		grid_keys: PackedStringArray = PackedStringArray()) -> bool:
	if not OPT_IN in OS.get_cmdline_user_args() or not _entries.is_empty():
		return false
	if generation.is_empty() or cells.is_empty() or material == null or not is_finite(side) or side <= 0.0:
		return false
	if not grid_keys.is_empty() and grid_keys.size() != cells.size():
		return false
	var prepared := {}
	for i in cells.size():
		var pair: Variant = cells[i]
		if not pair is Array or pair.size() != 2 or not pair[0] is ArrayMesh or not pair[1] is ArrayMesh:
			return false
		var near: ArrayMesh = pair[0]
		var plain: ArrayMesh = pair[1]
		if near.get_surface_count() == 0 or plain.get_surface_count() == 0:
			return false
		var box: AABB = near.get_aabb().merge(plain.get_aabb())
		if not box.position.is_finite() or not box.end.is_finite():
			return false
		var suffix := grid_keys[i] if not grid_keys.is_empty() else "%d@%.3f,%.3f,%.3f,%.3f" % [i, box.position.x, box.position.z, box.end.x, box.end.z]
		if suffix.is_empty():
			return false
		var key := generation + ":" + suffix
		if prepared.has(key):
			return false
		prepared[key] = {"pair": pair.duplicate(), "box": box, "state": CellState.MISSING,
			"node": null, "body": null, "attached_frame": -1}
	_entries = prepared
	_generation = generation
	_material = material
	_side = side
	return true


func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for key in _entries:
		out.append(key)
	out.sort()
	return out


func state(key: String) -> int:
	return int(_entries[key].state) if _entries.has(key) else -1


func bounds(key: String) -> AABB:
	return _entries[key].box if _entries.has(key) else AABB()


func interested(point: Vector3, radius: float) -> PackedStringArray:
	var out := PackedStringArray()
	if not point.is_finite() or not is_finite(radius) or radius < 0.0:
		return out
	for key in ids():
		var box: AABB = _entries[key].box
		# Inclusive overlap: both adjacent providers are needed at shared seams.
		var dx := maxf(0.0, maxf(box.position.x - point.x, point.x - box.end.x))
		var dz := maxf(0.0, maxf(box.position.z - point.z, point.z - box.end.z))
		if dx * dx + dz * dz <= radius * radius:
			out.append(key)
	return out


# Call on main thread only. A cell is never built twice. Use a bounded
# number of cells per frame: SKIN.show can upload meshes and create a shape.
func publish(key: String) -> bool:
	if not is_inside_tree() or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return false
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return false
	if not _make_cell(key):
		return false
	_mark_attached(key)
	return true


# Prepare only selected bootstrap cells on the detached world builder,
# exactly as BakedLand.build traditionally constructs everything off-tree.
# They enter physics when the actual MountainLevel joins, never rebuilt.
func prepare_initial(key: String) -> bool:
	if is_inside_tree() or not transform.is_equal_approx(Transform3D.IDENTITY):
		return false
	if not _make_cell(key):
		return false
	_entries[key].state = CellState.PREPARED
	return true


func _ready() -> void:
	for key in ids():
		if state(key)==CellState.PREPARED:
			_mark_attached(key)


func _mark_attached(key: String) -> void:
	_entries[key].attached_frame = Engine.get_physics_frames()
	_entries[key].state = CellState.ATTACHED


func _make_cell(key: String) -> bool:
	if not _entries.has(key) or state(key) != CellState.MISSING:
		return false
	var row: Dictionary = _entries[key]
	var chunk := Node3D.new()
	chunk.name = "StreamCell_%d" % get_child_count()
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.add_to_group("land")
	chunk.add_child(body)
	SKIN.show(chunk, body, row.pair, _material, _side)
	# Do not let WORLD_BUDGET merge streaming ownership across cells.
	chunk.get_child(1).name = "Near"
	chunk.get_child(2).name = "Plain"
	chunk.set_meta("region_cell_id", key)
	add_child(chunk)
	row.node = chunk
	row.body = body
	return true


# Certify a cell by checking actual collision registration and real authored
# world-space ray segments. A camera-only or cliff cell can be attached but
# must not count as arrival-ready unless its own route probes can be certified.
# No ray means no verified physical entry; not merely a successful add_child.
func certify(key: String, probes: Array) -> bool:
	if not is_inside_tree() or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return false
	if not _entries.has(key) or state(key) != CellState.ATTACHED:
		return false
	var row: Dictionary = _entries[key]
	if Engine.get_physics_frames() < int(row.attached_frame) + 2 or probes.is_empty():
		return false
	var body: StaticBody3D = row.body
	if not is_instance_valid(body) or not body.is_inside_tree() or PhysicsServer3D.body_get_shape_count(body.get_rid()) != 1:
		row.state = CellState.FAILED
		return false
	var space := get_world_3d().direct_space_state
	for probe: Variant in probes:
		if not probe is Array or probe.size() != 2 or not probe[0] is Vector3 or not probe[1] is Vector3:
			return false
		var from: Vector3 = probe[0]
		var to: Vector3 = probe[1]
		if not from.is_finite() or not to.is_finite() or from.is_equal_approx(to):
			return false
		var query := PhysicsRayQueryParameters3D.create(from, to, body.collision_layer)
		var hit := space.intersect_ray(query)
		if hit.get("collider") != body:
			return false
	row.state = CellState.READY
	return true


func can_arrive(at: Vector3, required: PackedStringArray = PackedStringArray()) -> bool:
	var keys := interested(at, 0.0)
	if keys.is_empty():
		return false
	for key in required:
		if not keys.has(key):
			keys.append(key)
	for key in keys:
		if state(key) != CellState.READY:
			return false
		var body: StaticBody3D = _entries[key].body
		if not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion():
			return false
	return true
