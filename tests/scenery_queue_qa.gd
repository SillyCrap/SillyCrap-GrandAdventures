extends SceneTree
## godot --headless -s tests/scenery_queue_qa.gd -- --experimental-baked-cell-stream --queue-bench
const RUNTIME := preload("res://scripts/land/baked_stream_runtime.gd")
const DRESS := preload("res://scripts/land/dress.gd")
var failed := 0
var checked := 0


class Recorder extends "res://scripts/land/scatter_batch_stream.gd":
	var physical := []
	var visual := []
	func _publish(key: String, _detached := false) -> void:
		physical.append(key)
	func _make_proxy(key: String) -> void:
		visual.append(key)


class FloorStates extends Node3D:
	enum CellState { MISSING, PREPARED, READY }
	func state(key: String) -> int:
		return CellState.READY if key == "hot" else CellState.PREPARED


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func _run() -> void:
	if not RUNTIME.OPT_IN in OS.get_cmdline_user_args():
		printerr("Use -- --experimental-baked-cell-stream for this source test")
		quit(1)
		return
	var city: Resource = load("res://assets/land/valley_city.res")
	city.ours()
	var cells := RUNTIME.new()
	var cover := Recorder.new()
	check(cells.configure("city", city.cells, StandardMaterial3D.new(), 24.0), "native cells")
	check(cover.configure(city.land(), city.strewn, cells, DRESS.chosen(city.land())), "authored scenery")
	var focus: Vector3 = city.cells[0][0].get_aabb().get_center()
	for key in cells.ids():
		var box := cells.bounds(key)
		for point: Vector3 in [box.position, box.get_center(), box.end]:
			for radius in [0.0, 3.0, 64.0]:
				var wanted := PackedStringArray()
				for other in cells.ids():
					var b := cells.bounds(other)
					var dx := maxf(0., maxf(b.position.x - point.x, point.x - b.end.x))
					var dz := maxf(0., maxf(b.position.z - point.z, point.z - b.end.z))
					if dx * dx + dz * dz <= radius * radius:
						wanted.append(other)
				check(cells.interested(point, radius) == wanted, "ordered inclusive providers " + key)
				var found := {}
				var nearby := cover._near_rows(point, radius)
				for row in nearby:
					found[row] = true
				var valid := found.size() == nearby.size()
				for row in cover._rows:
					if cover._distance(cover._rows[row].bounds, point) <= radius and not found.has(row):
						valid = false
				check(valid, "all nearby props without repeats " + key)
	cover.request_points([], 64.0, [focus])
	check(cover._wanted.is_empty() and cells._requested.is_empty() and not cover._proxy_wanted.is_empty(), "camera stays visual")
	cover.request_points([focus], 64.0)
	var physical := cover._wanted.duplicate()
	var visual := cover._proxy_wanted.duplicate()
	cover.request_points([focus], 64.0, [focus,focus])
	check(cover._wanted == physical and cover._proxy_wanted == visual and not physical.is_empty(), "coincident player and camera")
	check(cover._next_batch(cover._wanted, true).is_empty(), "nothing publishes over a cold cell")
	var queue := cover._proxy_wanted
	check(queue[cover._next_batch(queue, false)] == queue.values().min(), "nearest visual")
	if "--queue-bench" in OS.get_cmdline_user_args():
		_bench(cover)
	cover.free()
	cells.free()
	_wide()
	_schedule()
	print("SCENERY QUEUE ", checked - failed, "/", checked)
	quit(int(failed > 0))


func _wide() -> void:
	var tiles := []
	for span in [8192.,4.]:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * span
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plane.surface_get_arrays(0))
		tiles.append([mesh,mesh])
	var cells := RUNTIME.new()
	check(cells.configure("wide", tiles, StandardMaterial3D.new(), 24.0), "wide cell fixture")
	check(cells.interested(Vector3.ONE, 0.0) == cells.ids(), "wide plus narrow provider in one bin")
	check(cells.interested(Vector3.ZERO, 1.0e4) == cells.ids(), "whole map")
	cells.free()


func _schedule() -> void:
	var stream := Recorder.new()
	var floor_states := FloorStates.new()
	stream._terrain = floor_states
	stream._things = Node3D.new()
	stream._rows = {"waiting":{"deps":["hot","cold"]}, "next":{"deps":["hot"]}, "later":{"deps":["hot"]}}
	stream._wanted = {"waiting":0.0, "later":6.0, "next":1.0}
	stream._proxy_wanted = {"later":6.0, "next":1.0, "camera":2.0}
	stream._physics_process(0.016)
	stream._physics_process(0.016)
	check(stream.physical == ["next"], "closest ready batch, only once in a catch-up frame")
	check(stream.visual == ["camera"], "published row leaves both queues before visual selection")
	check(stream._wanted.has("waiting") and stream._wanted.has("later"), "blocked and deferred batches retained")
	check(stream._next_batch({"first":0.0,"second":0.0},false) == "first", "stable equal-distance order")
	stream._things.free()
	stream.free()
	floor_states.free()


func _bench(stream: Node3D) -> void:
	var ranks: Dictionary = stream._proxy_wanted
	for sort_all in [true,false]:
		var samples := []
		for i in 301:
			var t := Time.get_ticks_usec()
			if sort_all:
				var order := ranks.keys()
				order.sort_custom(func(a,b): return ranks[a] < ranks[b])
			else:
				stream._next_batch(ranks, false)
			samples.append(Time.get_ticks_usec() - t)
		samples.sort()
		print("Valley City ", ranks.size(), " visual entries, sort_all=", sort_all, " median_us=", samples[150])
