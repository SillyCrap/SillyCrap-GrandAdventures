extends Node3D
## Grass, flowers, ferns, reeds, pebbles: laid down in squares round whoever's about, and rolled up again behind them. The sums are
## done on other threads. fill(where) does it there and then (for pictures and tests).

const DRESS := preload("res://scripts/land/dress.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const SIDE := 8.0
static var thick := FINE.thick()                   # how much of it: 1 as ordered; less for handhelds or when there are four of you

var land
var cell_stream: Node3D # optional candidate, one Lawn per baked land
var kinds := []
var tiles := {}                           # which square -> its node, or null while it's being worked out
var _done := []
var _lock := Mutex.new()
var _jobs := {}
var _t := 1.0
var _reach := 0.0
var _centers: Array[Vector2i] = []
var _last_box := Rect2()
var _last_reach := -1.0
var _wanted := {}
var _pending := {}
var _maps_ready := false


func _ready() -> void:
	add_to_group("land_lawn")
	for k in kinds:
		k["far"] = FINE.reach(k.get("far", 40.0))
		k["swap"] = FINE.swap(k.get("swap", 0.0))
		_reach = maxf(_reach, k.far)
		k["_mesh"] = DRESS.meshes(land, k)
		k["_plain"] = DRESS.meshes(land, k, true) if k.has("plain") else []
		k["_paint"] = DRESS.material(land, k)


func _exit_tree() -> void:
	for id in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(id)
	for c in _jobs:
		if tiles.get(c) == null:
			tiles.erase(c)
	_jobs.clear()
	_done.clear()
	_last_reach = -1.0


func _process(dt: float) -> void:
	_t += dt
	if _t > 0.25: _t = 0.0; _look()
	if _jobs.is_empty():
		return
	for n in 3:
		_lock.lock(); var q: Variant = _done.pop_front(); _lock.unlock()
		if q == null: break
		if _jobs.has(q[0]): WorkerThreadPool.wait_for_task_completion(_jobs[q[0]]); _jobs.erase(q[0])
		if tiles.has(q[0]) and tiles[q[0]] == null:
			# A teleport can outrun a worker. Avoid creating GPU buffers for
			# a tile the current plan has already retired.
			if _wanted.has(q[0]):
				_lay(q[0], q[1])
			else:
				tiles.erase(q[0])


func _look() -> void:
	var centers: Array[Vector2i] = []
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D:
			_add_center(centers, p.global_position)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_add_center(centers, cam.global_position)
	var box: Rect2 = land.g.box()
	# The footprint depends on local tile coordinates, not sub-tile motion.
	# Terrain readiness is separate and must still be polled while stationary.
	if centers != _centers or box != _last_box or _reach != _last_reach:
		_replan(centers, box)
	var slots := 24 - _jobs.size()
	if slots <= 0 or _pending.is_empty():
		return
	var order := []
	for c in _pending:
		if _terrain_ready(c):
			order.append(c)
	# layer() creates a missing map. Create these on the owner thread before
	# several strew() workers could reach the same missing channel.
	if not _maps_ready and not order.is_empty() and not kinds.is_empty():
		for channel in ["road", "green", "snow", "wet"]:
			land.g.layer(channel)
		_maps_ready = true
	order.sort_custom(func(a, b): return _wanted[a] < _wanted[b])
	for i in mini(slots, order.size()):
		var c: Vector2i = order[i]
		_pending.erase(c)
		tiles[c] = null
		_jobs[c] = WorkerThreadPool.add_task(_work.bind(c, land, kinds, thick, _lock, _done))


func _add_center(centers: Array[Vector2i], point: Vector3) -> void:
	var eye := to_local(point)
	var c := Vector2i(floori(eye.x / SIDE), floori(eye.z / SIDE))
	if not centers.has(c):
		centers.append(c)


func _replan(centers: Array[Vector2i], box: Rect2) -> void:
	_centers = centers
	_last_box = box
	_last_reach = _reach
	_wanted.clear()
	_pending.clear()
	var r := ceili(_reach / SIDE)
	var extent := Vector2.ONE * ((2 * r + 1) * SIDE)
	for center in centers:
		# Each region sees every seat. Reject a distant region before scanning
		# the disk. fill() can place tiles outside the region, so account for
		# them on the first poll after a forced fill or a change of region.
		if tiles.is_empty() and not box.intersects(Rect2(Vector2(center - Vector2i(r, r)) * SIDE, extent)):
			continue
		for z in range(-r, r + 1):
			for x in range(-r, r + 1):
				if Vector2(x, z).length() * SIDE < _reach:
					var c := center + Vector2i(x, z)
					_wanted[c] = mini(_wanted.get(c, 999), x * x + z * z)
	for c in tiles.keys():
		if not _wanted.has(c) and tiles[c] != null:
			tiles[c].queue_free()
			tiles.erase(c)
	for c in _wanted:
		if not tiles.has(c) and box.intersects(Rect2(Vector2(c) * SIDE, Vector2.ONE * SIDE)):
			_pending[c] = true


func _terrain_ready(c:Vector2i)->bool:
	if not is_instance_valid(cell_stream):return true
	var at:=Vector2(c)*SIDE+Vector2.ONE*SIDE*.5
	var ids_:PackedStringArray=cell_stream.interested(to_global(Vector3(at.x,0,at.y)),SIDE*.72)
	if ids_.is_empty():return false
	for key in ids_:
		if cell_stream.state(key)!=cell_stream.CellState.READY:return false
	return true

# A worker callback bound to this Node can lock it against removal during a
# scene switch. Pass only the data and the synchronized result queue.
static func _work(c: Vector2i, source, types: Array, density: float, lock: Mutex, done: Array) -> void:
	var made := _sums(c, source, types, density)
	lock.lock()
	done.append([c, made])
	lock.unlock()


static func _sums(c: Vector2i, source, types: Array, density: float) -> Array:
	var out := []
	var box := Rect2(Vector2(c) * SIDE, Vector2.ONE * SIDE)
	for k in types:
		out.append(DRESS.strew(source, k, box, [], density))
	return out


func _lay(c: Vector2i, made: Array) -> void:
	var root := Node3D.new(); tiles[c] = root; add_child(root)
	for i in kinds.size():
		if made[i].is_empty(): continue
		var k: Dictionary = kinds[i]; var far: float = k.get("far", 40.0); var swap: float = k.get("swap", 0.0); var n: int = absi(c.x * 7 + c.y * 13) % k._mesh.size(); var a := DRESS._show(DRESS.many(k._mesh[n], made[i]), k._paint, root, k.name); a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.visibility_range_end = far
		if swap > 0.0:
			a.visibility_range_end = swap; var b := DRESS._show(DRESS.many(k._plain[n], made[i]), k._paint, root, k.name); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_begin = swap; b.visibility_range_end = far
			FINE.align_lod_bounds([a,b],FINE.multimesh_lod_bounds([k._mesh[n],k._plain[n]],made[i]))


func fill(at: Vector3) -> void:
	_last_reach = -1.0 # include manually filled tiles in the next retirement pass
	var here := to_local(at); var c := Vector2i(floori(here.x / SIDE), floori(here.z / SIDE)); var r := ceili(_reach / SIDE)
	for z in range(-r, r + 1):
		for x in range(-r, r + 1): var q := c + Vector2i(x, z); if tiles.get(q) == null and Vector2(x, z).length() * SIDE < _reach and _terrain_ready(q): _lay(q, _sums(q, land, kinds, thick))
