extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var hall:=load("res://dungeons/hall_of_mirrors.tscn").instantiate() as Node3D
	root.add_child(hall)
	await physics_frame
	await physics_frame
	var angles: Array[int]=[3,1,1,1]
	hall._angles=angles
	for i:int in range(4):hall._mirrors[i].rotation.y=float(angles[i])*PI/4.0
	hall._trace_dirty=3
	for i:int in range(5):await physics_frame
	hall._door.position.y=5.5
	# Native glTF exporter preserves actual authored geometry transforms.
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	var err:=doc.append_from_scene(hall,state)
	print("append ",err," optics ",hall._lit," stats ",hall.visual_batch_stats)
	if err==OK:
		err=doc.write_to_filesystem(state,"res://hall_review.glb")
	print("write ",err)
	quit(err)
