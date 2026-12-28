extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var hall:Node3D=load("res://dungeons/hall_of_mirrors.tscn").instantiate()
	root.add_child(hall)
	await physics_frame
	var rows:Array[String]=[]
	for c:CollisionShape3D in hall.find_children("*","CollisionShape3D",true,false):
		var b:=c.get_parent() as CollisionObject3D
		var shape:=c.shape
		var geometry:Variant
		if shape is BoxShape3D:geometry=shape.size
		elif shape is CylinderShape3D:geometry=Vector2(shape.radius,shape.height)
		else:geometry=shape.get_class()
		rows.append("%s:%s:%s:%s:%s"%[shape.get_class(),geometry,hall.global_transform.affine_inverse()*c.global_transform,b.collision_layer,b.collision_mask])
	rows.sort()
	print("COLLISION SHAPES ",rows.size()," SHA256 ","\n".join(rows).sha256_text())
	quit()
