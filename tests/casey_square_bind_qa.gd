extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var model := (load("res://assets/models/folk/casey_square_bind_qa.glb") as PackedScene).instantiate()
	root.add_child(model)
	var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	sk.reset_bone_poses()
	var verdict=true
	for side in ["L","R"]:
		for fore in [true,false]:
			var lower := sk.find_bone(("frontlower" if fore else "hindhock")+"."+side)
			var foot := sk.find_bone(("forecoffin" if fore else "hindcoffin")+"."+side)
			var opposite := sk.find_bone(("forecoffin" if fore else "hindcoffin")+(".R" if side=="L" else ".L"))
			var before := sk.get_bone_global_pose(foot).origin
			var other := sk.get_bone_global_pose(opposite).origin
			var rest := sk.get_bone_rest(lower).basis.get_rotation_quaternion()
			var axis := sk.get_bone_global_rest(lower).basis.orthonormalized().inverse()*Vector3.RIGHT
			var bend := .61 if fore else -.58
			sk.set_bone_pose_rotation(lower,rest*Quaternion(axis,bend))
			var moved := sk.get_bone_global_pose(foot).origin-before
			var unaffected := sk.get_bone_global_pose(opposite).origin.distance_to(other)
			sk.reset_bone_pose(lower)
			var restore := sk.get_bone_global_pose(foot).origin.distance_to(before)
			var ok := absf(moved.z)>.07 and unaffected<.00001 and restore<.00001
			print("NEUTRAL JOINT ",side," ", "fore" if fore else "hind", " displacement ",moved,", opposite error ",unaffected,", reset error ",restore)
			verdict=verdict and ok
	print("CASEY NEUTRAL ISOLATION ",verdict)
	quit(0 if verdict else 1)
