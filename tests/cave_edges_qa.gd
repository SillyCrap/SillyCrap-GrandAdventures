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
	ground.free()
	print("CAVE EDGES ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
