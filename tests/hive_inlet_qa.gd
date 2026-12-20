extends SceneTree
## godot --headless --script tests/hive_inlet_qa.gd
## Check the actual triangles on both sides of the animated spill.
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		push_error(reason)


func _run() -> void:
	var run = load("res://scripts/cave_honey_outflow.gd")
	var face = load("res://scripts/bee_cave_facade.gd")
	var passage = load("res://scripts/bee_cave_passage.gd")
	var scene := Node3D.new()
	root.add_child(scene)
	var land = load("res://scripts/terrain.gd").new()
	# Synthetic diagonal bank with both crossfall and changes in grade.
	land.w = 40
	land.d = 65
	for z in land.d:
		for x in land.w:
			land.heights.append(-30.1-(z-42)*.25+.21*sin(x+z*.3))
	var at: Vector3 = passage.MOUTH
	face.add_to(scene,land,at)
	run.add_to(scene,land,at,-32.3)
	var source := scene.get_node("HoneySeamHeadwall/Honey in the Fractures") as MeshInstance3D
	var rock := scene.get_node("HoneySeamHeadwall/FracturedApron") as MeshInstance3D
	var river := scene.get_node("HoneyRiverFromCave") as MeshInstance3D
	var stream := river.mesh.surface_get_arrays(0)
	var wall: PackedVector3Array = source.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var seam: PackedVector3Array = run.inlet(land,at)
	# SurfaceTool may change the vertex order while generating tangents.
	var points_on_bank: PackedVector3Array = stream[Mesh.ARRAY_VERTEX]
	var painted: PackedColorArray = stream[Mesh.ARRAY_COLOR]
	for i in seam.size():
		_check(wall.has(seam[i]),"Open lip on headwall at %d"%i)
		_check(points_on_bank.has(seam[i]),"Gap at bank %d"%i)
	for i in points_on_bank.size():
		if seam.has(points_on_bank[i]):
			_check(painted[i].a == 0.0,"Motion at pinned seam")
	var end: Vector2 = Vector2(at.x,at.z)+run.KNOTS[-1]
	_check(points_on_bank.has(Vector3(end.x,-32.3+.016,end.y)),"Outflow missed basin")
	var vertices := 0
	var corners := 0
	for item in [rock,source]:
		var arrays: Array = item.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		vertices += points.size()
		corners += arrays[Mesh.ARRAY_INDEX].size()
		for v in points:
			var p := v-at
			if not p.is_finite() or (absf(p.x)<1.85 and p.y<2.85):
				_check(false,"Check approach clearance at %s"%v)
				break
	_check(scene.find_children("*","CollisionObject3D",true,false).is_empty(),"Art added collision")
	_check(vertices < corners,"Expected indexed headwall and honey")
	print("Inlet contacts ",seam.size()," indexed vertices ",vertices," / ",corners)
	land.free()
	print("HIVE INLET ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
