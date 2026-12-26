extends SceneTree
## godot --headless -s tests/terrain_collision_memory_qa.gd -- --experimental-baked-cell-stream
## Append --collision-bench to time identical cold builds of 12 Valley City sets.
const FACES := preload("res://scripts/land/collision_faces.gd")
const SKIN := preload("res://scripts/land/skin.gd")
const STREAM := preload("res://scripts/land/cell_stream.gd")
var failed := 0
var checked := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func _run() -> void:
	var baked: Resource = load("res://assets/land/valley_city.res")
	var cells: Array = baked.cells
	check(not cells.is_empty(), "real authored terrain")
	if "--collision-bench" in OS.get_cmdline_user_args():
		_bench(cells, false)
		_bench(cells, true)
	var land := Node3D.new()
	var body := StaticBody3D.new()
	land.add_child(body)
	var mat := StandardMaterial3D.new()
	var triangles := 0
	for i in cells.size():
		var pair: Array = cells[i]
		SKIN.show(land, body, pair, mat, SKIN.CELL * baked.step)
		var actual: ConcavePolygonShape3D = body.get_child(i).shape
		var near: MeshInstance3D = land.get_child(i * 2 + 1)
		var far: MeshInstance3D = land.get_child(i * 2 + 2)
		check(near.mesh == pair[0] and far.mesh == pair[1] and near.material_override == mat and far.material_override == mat, "original rendering %d" % i)
		var expected: PackedVector3Array = pair[0].get_faces()
		check(actual.get_faces().to_byte_array() == expected.to_byte_array() and not actual.backface_collision, "near collision %d" % i)
		check(FACES.extract(pair[1]).to_byte_array() == pair[1].get_faces().to_byte_array(), "plain surface %d" % i)
		triangles += expected.size() / 3
	land.free()
	print("Valley City ", cells.size(), " cells, ", triangles, " physical triangles")
	_extra_formats()
	_shells(mat)
	if STREAM.OPT_IN in OS.get_cmdline_user_args():
		await _stream(mat)
	print("TERRAIN COLLISION ",checked - failed,"/",checked)
	quit(int(failed > 0))


func _extra_formats() -> void:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# Off-grid positions, a degenerate triangle, repeated corners and no indices.
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.00006, -74.04203, 0.0), Vector3.ZERO,
		Vector3(420.12007, 0.0, -304.99997), Vector3.ONE, Vector3.ONE, Vector3.UP])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	check(FACES.extract(mesh).to_byte_array() == mesh.get_faces().to_byte_array(), "unindexed")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	check(FACES.extract(mesh) == mesh.get_faces(), "multi-surface fallback")
	var peak := PlaneMesh.new()
	peak.subdivide_width = 49
	peak.subdivide_depth = 59
	var mountain := ArrayMesh.new()
	var surface := peak.surface_get_arrays(0)
	var v: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] = v[i] * 37.15322 + Vector3(-445.8765, sin(i) * 8.17 + 86.203, 1370.11234)
	surface[Mesh.ARRAY_VERTEX] = v
	mountain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	check(FACES.extract(mountain).to_byte_array() == mountain.get_faces().to_byte_array(), "distant ridges")
	check(mountain.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == v, "source vertices unchanged")
	var box := BoxMesh.new()
	check(FACES.extract(box) == box.get_faces(), "primitive fallback")


func _shells(mat: Material) -> void:
	var ground := preload("res://scripts/land/ground.gd").new(Vector2(-36, -36), Vector2(72, 72))
	var land = load("res://scripts/land/works.gd").new(ground, {"seed": 42})
	var cave := preload("res://scripts/land/features/cave.gd")
	cave.cave(land, {"at": Vector2.ZERO, "into": Vector2.RIGHT, "kind": "jade"})
	var lining: Node3D = cave.lining(land, land.caves[0])
	var faces: PackedVector3Array = lining.get_child(0).mesh.get_faces()
	var shape: ConcavePolygonShape3D = lining.get_child(1).get_child(0).shape
	check(not faces.is_empty() and shape.backface_collision and shape.get_faces() == faces, "two-sided cave lining")
	land._after.clear()
	lining.free()
	var mine = load("res://scripts/jade_honeyvein_lower.gd").new()
	var st: SurfaceTool = mine._surface()
	for corner in [Vector3.ZERO, Vector3(1.87546, 0, 0), Vector3.FORWARD]:
		st.add_vertex(corner)
	mine._attach(st, "BeddedStoneAndSnow", mat, true)
	var stone: MeshInstance3D = mine.get_child(0)
	shape = mine.get_child(1).get_child(0).shape
	check(shape.backface_collision and shape.get_faces() == stone.mesh.get_faces(), "two-sided mine")
	var walls := preload("res://scripts/camera_walls.gd")
	check(walls.install(mine) == 1, "camera body installed")
	var wall: StaticBody3D = stone.get_node("CameraWall")
	check(wall.collision_layer == walls.LAYER and wall.get_child(0).shape.get_faces() == shape.get_faces(), "camera wall faces and layer")
	mine.free()


func _stream(mat: Material) -> void:
	var cells := []
	for x in [-2.0, 2.0]:
		var tile := PlaneMesh.new()
		tile.size = Vector2(4.0, 4.0)
		tile.center_offset = Vector3(x, 1.23456, 0.0)
		var surface := ArrayMesh.new()
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tile.surface_get_arrays(0))
		cells.append([surface, surface])
	var host := STREAM.new()
	check(host.configure("contact", cells, mat, 4.0, PackedStringArray(["west", "east"])), "configure")
	check(host.prepare_initial("contact:west"), "detached spawn tile")
	root.add_child(host)
	check(host.publish("contact:east"), "runtime neighbour")
	for i in 4:
		await physics_frame
	for x in [-1.0, 1.0]:
		var key := "contact:west" if x < 0.0 else "contact:east"
		var foot := Vector3(x, 1.2346, 0.0)
		check(host.certify(key, [[foot + Vector3.UP, foot - Vector3.UP]]), "native body ray " + key)
		check(host.can_arrive(foot), "accept arrival " + key)
	check(host.can_arrive(Vector3(0.0, 1.2346, 0.0)), "shared seam")
	host.free()


func _bench(cells: Array, direct: bool) -> void:
	# New resources on each side ensure no cache was warmed by the comparison.
	var meshes: Array[ArrayMesh] = []
	var shapes: Array[ConcavePolygonShape3D] = []
	for repeat in 12:
		for pair in cells:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pair[0].surface_get_arrays(0))
			meshes.append(mesh)
	var start := OS.get_static_memory_usage()
	var t := Time.get_ticks_usec()
	for mesh in meshes:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(FACES.extract(mesh) if direct else mesh.get_faces())
		shapes.append(shape)
	var num_faces := 0
	for shape in shapes:
		num_faces += shape.get_faces().size() / 3
	var elapsed := Time.get_ticks_usec() - t
	var added := OS.get_static_memory_usage() - start
	print("Collision ", "direct" if direct else "Mesh.get_faces()", " cells=", meshes.size(),
		" triangles=", num_faces, " elapsed_ms=", elapsed / 1000.0, " retained_static_bytes=", added)
