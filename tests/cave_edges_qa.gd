extends SceneTree
## Fast fixture for cave mesh budgets and the lanes under the painted overhangs.
## godot --headless --script tests/cave_edges_qa.gd
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	# The overhead shaft queries terrain height once at its window. Supply
	# just the four samples needed for that query in this geometry fixture.
	var ground = load("res://scripts/terrain.gd").new()
	ground.w = 2
	ground.d = 2
	ground.heights = PackedFloat32Array([-30.,-30.,-30.,-30.])
	var area := Node3D.new()
	root.add_child(area)
	var passage = load("res://scripts/bee_cave_passage.gd").new().build(ground,2)
	area.add_child(passage)
	var lanes: Array[PackedVector3Array] = []
	var relief = load("res://scripts/jade_excavation_relief.gd").dress(area,lanes)
	area.add_child(load("res://scripts/jade_ash_adit.gd").new().build())
	var vertices := 0
	var corners := 0
	for node in area.find_children("*","MeshInstance3D",true,false):
		if not node.get_parent() is StaticBody3D or not node.mesh is ArrayMesh:
			continue
		var shell := node.mesh as ArrayMesh
		for i in shell.get_surface_count():
			vertices += shell.surface_get_array_len(i)
			corners += shell.surface_get_array_index_len(i)
	_check(vertices > 0 and vertices * 2 < corners, "Expected indexed underground shells")
	print("Shell vertices ",vertices," referenced by ",corners," corners")
	for id in ["JadeArchBed","JadeArchVein"]:
		var part := relief.get_node(id) as MeshInstance3D
		_check(part.layers == 2 and part.mesh.get_surface_count() == 1,"Check ore batching or layer")
		_check(part.position == relief.SHAFT_START,"Ore displaced from shaft")
		var faces := part.mesh.get_faces()
		var blocked := 0
		for i in range(0,faces.size(),3):
			var low := faces[i].min(faces[i+1]).min(faces[i+2])
			var high := faces[i].max(faces[i+1]).max(faces[i+2])
			if low.y < 3.20 and low.x < 1.60 and high.x > -1.60:
				blocked += 1
		_check(blocked == 0, "%s intrudes on the cart envelope (%d faces)" % [id,blocked])
	var stations: Array[Vector3] = passage._stations()
	for id in ["HoneyGrottoBed","HoneyGrottoVein"]:
		var part := passage.get_node(id) as MeshInstance3D
		_check(part.layers == 2 and part.mesh.get_surface_count() == 1,"Check grotto batching or layer")
		var failed_points := 0
		var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for local in points:
			var p := part.position + local
			var nearest := stations[0]
			for center in stations:
				if absf(p.z-center.z) < absf(p.z-nearest.z):
					nearest = center
			if p.z > -151.0 or p.z < -185.0:
				failed_points += 1
			if absf(p.x-nearest.x) < 1.84 and p.y-passage.floor_at_z(p.z) < 2.80:
				failed_points += 1
		_check(failed_points == 0,"%s crosses shaft, ramp or chamber joint (%d)" % [id,failed_points])
	load("res://scripts/bee_chamber_terraces.gd").dress(area,passage.CHAMBER)
	var falls := area.get_node("CaveWallTerraces/AmberFallsVein") as MeshInstance3D
	_check(falls.layers == 2 and falls.get_aabb().position.y > 3.2,"Check overhead amber clearance")
	ground.free()
	print("CAVE EDGES ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
