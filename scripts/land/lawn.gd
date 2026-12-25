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


func _ready() -> void:
	add_to_group("land_lawn")
	for k in kinds: k["far"] = FINE.reach(k.get("far", 40.0)); k["swap"] = FINE.swap(k.get("swap", 0.0)); _reach = maxf(_reach, k.far); k["_mesh"] = DRESS.meshes(land, k); k["_plain"] = DRESS.meshes(land, k, true) if k.has("plain") else []; k["_paint"] = DRESS.material(land, k)


func _exit_tree() -> void:
	for id in _jobs.values(): WorkerThreadPool.wait_for_task_completion(id)
	_jobs.clear()


func _process(dt: float) -> void:
	_t += dt
	if _t > 0.25: _t = 0.0; _look()
	for n in 3:
		_lock.lock(); var q: Variant = _done.pop_front(); _lock.unlock()
		if q == null: break
		if _jobs.has(q[0]): WorkerThreadPool.wait_for_task_completion(_jobs[q[0]]); _jobs.erase(q[0])
		if tiles.has(q[0]) and tiles[q[0]] == null: _lay(q[0], q[1])


func _look() -> void:
	var eyes := []
	for p in get_tree().get_nodes_in_group("pet"): if p is Node3D: eyes.append(to_local(p.global_position))
	var cam := get_viewport().get_camera_3d(); if cam: eyes.append(to_local(cam.global_position))
	var want := {}
	for e in eyes:
		var c := Vector2i(floori(e.x / SIDE), floori(e.z / SIDE)); var r := ceili(_reach / SIDE)
		for z in range(-r, r + 1): for x in range(-r, r + 1): if Vector2(x, z).length() * SIDE < _reach: want[c + Vector2i(x, z)] = mini(want.get(c + Vector2i(x, z), 999), x * x + z * z)
	var box: Rect2 = land.g.box()
	for c in tiles.keys(): if not want.has(c) and tiles[c] != null: tiles[c].queue_free(); tiles.erase(c)
	var order := want.keys().filter(func(c): return not tiles.has(c) and box.intersects(Rect2(Vector2(c) * SIDE, Vector2.ONE * SIDE)) and _terrain_ready(c)); order.sort_custom(func(a, b): return want[a] < want[b])
	for c in order.slice(0, 24 - _jobs.size()): tiles[c] = null; _jobs[c] = WorkerThreadPool.add_task(_work.bind(c))


func _terrain_ready(c:Vector2i)->bool:
	if not is_instance_valid(cell_stream):return true
	var at:=Vector2(c)*SIDE+Vector2.ONE*SIDE*.5
	var ids_:PackedStringArray=cell_stream.interested(to_global(Vector3(at.x,0,at.y)),SIDE*.72)
	if ids_.is_empty():return false
	for key in ids_:
		if cell_stream.state(key)!=cell_stream.CellState.READY:return false
	return true

func _work(c: Vector2i) -> void: var made := _sums(c); _lock.lock(); _done.append([c, made]); _lock.unlock()


func _sums(c: Vector2i) -> Array:
	var out := []; for k in kinds: out.append(DRESS.strew(land, k, Rect2(Vector2(c) * SIDE, Vector2.ONE * SIDE), [], thick))
	return out


func _lay(c: Vector2i, made: Array) -> void:
	var root := Node3D.new(); tiles[c] = root; add_child(root)
	for i in kinds.size():
		if made[i].is_empty(): continue
		var k: Dictionary = kinds[i]; var far: float = k.get("far", 40.0); var swap: float = k.get("swap", 0.0); var n: int = absi(c.x * 7 + c.y * 13) % k._mesh.size(); var a := DRESS._show(DRESS.many(k._mesh[n], made[i]), k._paint, root, k.name); a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.visibility_range_end = far
		if swap > 0.0: a.visibility_range_end = swap; var b := DRESS._show(DRESS.many(k._plain[n], made[i]), k._paint, root, k.name); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_begin = swap; b.visibility_range_end = far


func fill(at: Vector3) -> void:
	var here := to_local(at); var c := Vector2i(floori(here.x / SIDE), floori(here.z / SIDE)); var r := ceili(_reach / SIDE)
	for z in range(-r, r + 1):
		for x in range(-r, r + 1): var q := c + Vector2i(x, z); if tiles.get(q) == null and Vector2(x, z).length() * SIDE < _reach and _terrain_ready(q): _lay(q, _sums(q))
