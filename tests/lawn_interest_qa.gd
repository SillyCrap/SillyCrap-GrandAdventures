extends SceneTree
## godot --headless -s tests/lawn_interest_qa.gd
## Append --lawn-bench for the cost of polling 16 regions with 5 seats.
const LAWN := preload("res://scripts/land/lawn.gd")
const GROUND := preload("res://scripts/land/ground.gd")
const DRESS := preload("res://scripts/land/dress.gd")
var checked := 0
var failed := 0


class Gate extends Node3D:
	enum CellState { MISSING, READY }
	var available := false
	var queries := 0
	func interested(_at: Vector3, _radius: float) -> PackedStringArray:
		queries += 1
		return PackedStringArray(["floor"])
	func state(_key: String) -> int:
		return CellState.READY if available else CellState.MISSING


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func _run() -> void:
	var pets := []
	for i in 5:
		var p := Node3D.new()
		p.add_to_group("pet")
		root.add_child(p)
		p.position = Vector3(i * 1.25, 0.0, i * 1.5)
		pets.append(p)
	if "--lawn-bench" in OS.get_cmdline_user_args():
		_bench(pets)
	var gate := Gate.new()
	root.add_child(gate)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var lawn := LAWN.new()
	lawn.land = {"g": GROUND.new(Vector2(-64,-64), Vector2(128,128))}
	lawn.cell_stream = gate
	root.add_child(lawn)
	lawn.set_process(false)
	lawn._reach = 20.0
	lawn.position = Vector3(4.75, -2, -1.0)
	lawn.rotation.y = 0.8
	camera.position = lawn.to_global(Vector3(-48.1, 1, 40))
	for i in 5:
		pets[i].position = lawn.to_global(Vector3((i - 2) * 8.0, 3.0, -0.03))
	var eyes := pets.duplicate()
	eyes.append(camera)
	lawn._look()
	var want := _reference(lawn, eyes)
	check(lawn.tiles.is_empty() and gate.queries > 0, "cold ground stays empty")
	check(lawn._pending == want, "all rotated local seats and camera, including negative edges")
	var calls := gate.queries
	lawn._look()
	check(gate.queries > calls, "stationary retry")
	gate.available = true
	lawn._look()
	check(lawn._jobs.size() == mini(want.size(),24), "worker cap")
	_drain(lawn)
	check(_tile_set(lawn) == want, "every eligible tile appears")
	check(lawn._pending.is_empty(), "plan drained")
	var same := lawn.tiles.duplicate()
	pets[0].global_position += Vector3.UP
	lawn._look()
	check(same == lawn.tiles and lawn._jobs.is_empty(), "no rebuild on vertical motion")
	for actor in eyes:
		actor.position = lawn.to_global(Vector3(60, 0, -55))
	lawn._look()
	check(not lawn._jobs.is_empty(), "crossing a boundary schedules new tiles")
	for actor in eyes:
		actor.position += Vector3(1024,0,0)
	lawn._look()
	_drain(lawn)
	check(lawn.tiles.is_empty() and lawn._jobs.is_empty(), "teleport discards late buffers")
	camera.position = lawn.to_global(Vector3(-7, 0, 24.01))
	_drain(lawn)
	check(_tile_set(lawn) == _reference(lawn, eyes), "camera-only return")
	lawn.fill(lawn.to_global(Vector3(40, 0, -10)))
	lawn._look()
	var active:=_tile_set(lawn);var required:=_reference(lawn,eyes)
	check(required.keys().all(func(c):return active.has(c)) and active.keys().all(func(c):
		if required.has(c):return true
		for eye in eyes:
			var p:=lawn.to_local(eye.global_position)
			if lawn._cell_distance(c-Vector2i(floori(p.x/8),floori(p.z/8)),true)<lawn._resident_reach()+LAWN.DESKTOP_RETIRE:return true
		return false), "manual fill retires outside bounded retention ring")
	lawn.free()
	gate.free()
	camera.free()
	_grass(pets)
	for p in pets:
		p.free()
	print("LAWN INTEREST ", checked - failed, "/", checked)
	quit(int(failed > 0))


func _reference(lawn: Node3D, eyes: Array) -> Dictionary:
	# Independent brute-force enumeration over the entire 128 m fixture.
	var result := {}
	for x in range(-8, 8):
		for z in range(-8, 8):
			for eye in eyes:
				var p := lawn.to_local(eye.global_position)
				var offset := Vector2(x - floori(p.x / 8.0), z - floori(p.z / 8.0))
				var conservative:bool=not load("res://scripts/visual/how_fine.gd").lite
				if conservative:offset=(offset.abs()-Vector2.ONE).max(Vector2.ZERO)
				if offset.length() * 8.0 < lawn._resident_reach():
					result[Vector2i(x,z)] = true
	return result


func _tile_set(lawn: Node3D) -> Dictionary:
	var result := {}
	for c in lawn.tiles:
		if is_instance_valid(lawn.tiles[c]):
			result[c] = true
	return result


func _drain(lawn: Node3D) -> void:
	for i in 2500:
		lawn._look()
		lawn._process(0.0)
		if lawn._jobs.size() > 24:
			check(false, "bounded worker queue")
			return
		if lawn._jobs.is_empty() and lawn._pending.is_empty():
			return
		OS.delay_usec(100)
	check(false, "workers did not drain")


func _grass(pets: Array) -> void:
	var ground := GROUND.new(Vector2(-64,-64), Vector2(128,128))
	var land = load("res://scripts/land/works.gd").new(ground, {"seed": 12})
	ground.layer("green").fill(1.0)
	var grass: Dictionary = DRESS.chosen(land).filter(func(k): return k.name == "grass")[0]
	grass.wants = []
	grass.far = 10.0
	for p in pets:
		p.position = Vector3(1,0,1)
	var holder := Node3D.new()
	root.add_child(holder)
	var lawn = DRESS.make_lawn(land, holder, [grass])
	lawn.set_process(false)
	_drain(lawn)
	var tile: Node3D = lawn.tiles[Vector2i.ZERO]
	var expected := DRESS.strew(land, grass, Rect2(0,0,8,8), [], LAWN.thick)
	check(not expected.is_empty() and tile.get_child_count() > 0, "actual grass worker published")
	var view: MultiMeshInstance3D = tile.get_child(0)
	check(view.multimesh.instance_count * 20 == expected.size(), "unchanged grass density")
	check(view.multimesh.mesh == grass._mesh[0] and view.material_override == grass._paint, "authored mesh and material")
	check(view.visibility_range_end == (grass.swap if grass.swap > 0 else grass.far), "original draw range")
	for actor in pets:
		actor.position = Vector3(47.5, 0, 47.5)
	lawn._look()
	check(not lawn._jobs.is_empty(), "shutdown with real placement jobs")
	lawn.free()
	check(not is_instance_valid(lawn), "release a lawn during a scene switch")
	holder.free()


func _bench(pets: Array) -> void:
	var regions := []
	for i in 16:
		var lawn := LAWN.new()
		lawn.land = {"g": GROUND.new(Vector2(-64,-64), Vector2(128,128))}
		lawn.position = Vector3(i * 155.0,0,0)
		root.add_child(lawn)
		lawn.set_process(false)
		lawn._reach = 40.0
		regions.append(lawn)
	for moving in [false,true]:
		var values := []
		for t in 30:
			if moving:
				for i in pets.size():
					pets[i].position = Vector3(i * 2.375 + t * 16,0,10.5 * (i - 2))
			var begin := Time.get_ticks_usec()
			for lawn in regions:
				lawn._look()
			values.append(Time.get_ticks_usec() - begin)
			for lawn in regions:
				lawn._process(0.0)
		values.sort()
		print("16 regions, 5 seats moving=",moving," poll median_us=",values[15]," p90_us=",values[26])
	for lawn in regions:
		lawn.free()
