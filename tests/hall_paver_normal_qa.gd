extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var hall:Node3D=load("res://dungeons/hall_of_mirrors.tscn").instantiate()
	root.add_child(hall);await physics_frame
	var up:int=0;var down:int=0
	for n:MeshInstance3D in hall.find_children("*","MeshInstance3D",true,false):
		if n.material_override==null or not n.material_override.resource_name.begins_with("paver_"):continue
		var arrays:=n.mesh.surface_get_arrays(0)
		var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i:int in range(pts.size()):
			var p:=n.global_transform*pts[i]
			if p.y>-.022 and p.y<.002:
				var normal:Vector3=n.global_basis*normals[i]
				if normal.y>.3:up+=1
				if normal.y<-.3:down+=1
	print("paver near-floor normals up ",up," down ",down)
	quit(0 if up>down else 1)
