extends SceneTree
## Dump the native imported source-mesh order for offline repainting.
func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var out := OS.get_environment("BELTON_SKIN_SOURCE")
	if out.is_empty():
		printerr("Set BELTON_SKIN_SOURCE to an existing writable directory.")
		quit(1)
		return
	var body: Node3D = load("res://assets/models/folk/belton.glb").instantiate()
	root.add_child(body)
	for child: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if child.skin == null or child.mesh.get_surface_count() != 1:
			continue
		var arrays := child.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var triangles := FileAccess.open(out + "/belton-ix.tsv",FileAccess.WRITE)
		var vertices := FileAccess.open(out + "/belton-bind.tsv",FileAccess.WRITE)
		if triangles == null or vertices == null:
			quit(1)
			return
		for i in range(0,indices.size(),3):
			triangles.store_line("%d\t%d\t%d" % [indices[i], indices[i+1], indices[i+2]])
		for i in positions.size():
			var p := positions[i]
			var line := "%d\t%.6f\t%.6f\t%.6f" % [i,p.x,p.y,p.z]
			for j in 4:
				line += "\t%d\t%.6f" % [bones[i*4+j], weights[i*4+j]]
			vertices.store_line(line)
		break
	body.free()
	quit()
