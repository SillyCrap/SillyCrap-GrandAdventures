extends Node3D
## Experimental one-way publication of actual baked terrain cells.
## No production caller. A world adapter must explicitly opt in and own
## adjacent terrain providers, decoration, route/seat pins and save state.
## This shares the exact mesh references, material and SKIN.show() path.
## It does not decode a whole .res more cheaply or unload a resident cell.

const SKIN := preload("res://scripts/land/skin.gd")
const OPT_IN := "--experimental-baked-cell-stream"
enum CellState { MISSING, ATTACHED, READY, FAILED, PREPARED }
## Synchronous invalidation BEFORE any previously certified physical
## provider is removed. Existing monotone readers never emit this.
signal physical_residency_invalidated(epoch:int,key:String)
var _physical_residency_epoch:=0

var _entries: Dictionary = {}
var _generation := ""
var _material: Material
var _side := 0.0
const BIN := 64.0
var _sorted_ids := PackedStringArray()
var _bins := {}
var _wide_ids := PackedStringArray()
var _attaching := {}


# Source testing is explicitly opted in. Normal exported runtime admits
# only the actual signed package adapter, never a user dictionary/boolean.
static func stream_allowed(permit:RefCounted=null)->bool:
	if OPT_IN in OS.get_cmdline_user_args() and not OS.has_feature("template"):return true
	return is_instance_valid(permit) and permit.get_script()!=null and permit.get_script().resource_path=="res://scripts/world/verified_world_stream_package.gd" and permit.is_verified_for_stream()


# A generation identifies one exact prepared bake (including any runtime cuts).
# Explicit grid_keys are preferred from a future bake manifest. Existing bakes
# compact out empty cells, so fallback uses a spatial AABB + stable ordinal
# qualified by generation, NOT a guessed grid coordinate.
func configure(generation: String, cells: Array, material: Material, side: float,
		grid_keys: PackedStringArray = PackedStringArray(), permit:RefCounted=null) -> bool:
	if not stream_allowed(permit) or not _entries.is_empty():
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
	_sorted_ids=PackedStringArray(_entries.keys());_sorted_ids.sort()
	for key in _sorted_ids:
		var box:AABB=_entries[key].box
		var x0:=floori(box.position.x/BIN);var x1:=floori(box.end.x/BIN)
		var z0:=floori(box.position.z/BIN);var z1:=floori(box.end.z/BIN)
		if (x1-x0+1)*(z1-z0+1)>4096:
			_wide_ids.append(key);continue
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):
				var bin:=Vector2i(x,z)
				if not _bins.has(bin):_bins[bin]=[]
				_bins[bin].append(key)
	# Each bin was filled once in sorted ID order. A single-bin query can
	# borrow its packed array without hashing, copying or sorting it again.
	for bin in _bins:
		_bins[bin] = PackedStringArray(_bins[bin])
	return true


func ids() -> PackedStringArray:
	return _sorted_ids.duplicate()


func state(key: String) -> int:
	return int(_entries[key].state) if _entries.has(key) else -1


func bounds(key: String) -> AABB:
	return _entries[key].box if _entries.has(key) else AABB()


func interested(point: Vector3, radius: float) -> PackedStringArray:
	var out := PackedStringArray()
	if not point.is_finite() or not is_finite(radius) or radius < 0.0:
		return out
	var candidates:=_near_ids(point,radius)
	for key in candidates:
		var box: AABB = _entries[key].box
		# Inclusive overlap: both adjacent providers are needed at shared seams.
		var dx := maxf(0.0, maxf(box.position.x - point.x, point.x - box.end.x))
		var dz := maxf(0.0, maxf(box.position.z - point.z, point.z - box.end.z))
		if dx * dx + dz * dz <= radius * radius:
			out.append(key)
	return out


func _near_ids(point:Vector3,radius:float)->PackedStringArray:
	var x0:=floori((point.x-radius)/BIN);var x1:=floori((point.x+radius)/BIN)
	var z0:=floori((point.z-radius)/BIN);var z1:=floori((point.z+radius)/BIN)
	if x0 == x1 and z0 == z1 and _wide_ids.is_empty():
		return _bins.get(Vector2i(x0,z0), PackedStringArray())
	if (x1-x0+1)*(z1-z0+1)>4096:return _sorted_ids
	var found:={}
	for key in _wide_ids:found[key]=true
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			for key in _bins.get(Vector2i(x,z),[]):found[key]=true
	var result:=PackedStringArray(found.keys());result.sort()
	return result


func attached_ids()->PackedStringArray:
	return PackedStringArray(_attaching.keys())


func mark_failed(key:String)->void:
	if _entries.has(key) and state(key)==CellState.ATTACHED:
		_entries[key].state=CellState.FAILED
		_attaching.erase(key)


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
	_attaching[key]=true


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
		mark_failed(key)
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
	_attaching.erase(key)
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

## Only an already independently protected retirement caller may use
## this native teardown helper. Caller must have installed the original
## skyline proxy and proved all complete owner/seat/transport interests.
## No existing signed or ordinary caller activates physical retirement.
func _retire_native_cell(key:String)->bool:
	if not is_inside_tree() or OS.get_thread_caller_id()!=OS.get_main_thread_id() or state(key)!=CellState.READY:return false
	var row:Dictionary=_entries[key]
	var chunk:Node3D=row.node
	var body:StaticBody3D=row.body
	if not is_instance_valid(chunk) or chunk.get_parent()!=self or not chunk.is_inside_tree() or chunk.is_queued_for_deletion() or not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion() or PhysicsServer3D.body_get_shape_count(body.get_rid())!=1:return false
	# Old own-collider certification and cached host positive admissions
	# become invalid before unregistering the actual native collision.
	row.state=CellState.MISSING
	row.node=null
	row.body=null
	row.attached_frame=-1
	_attaching.erase(key)
	_physical_residency_epoch+=1
	physical_residency_invalidated.emit(_physical_residency_epoch,key)
	remove_child(chunk)
	chunk.queue_free()
	return true

func physical_residency_epoch()->int:return _physical_residency_epoch