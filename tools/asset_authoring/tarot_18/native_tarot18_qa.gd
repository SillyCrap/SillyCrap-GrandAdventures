extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var err := gltf.append_from_file("res://tarot_18_feral_honey_thief_rigged.glb", state)
	if err != OK:
		printerr("GLTF FAIL ",err)
		quit(1)
		return
	var actor := gltf.generate_scene(state)
	root.add_child(actor)
	var skeletons := actor.find_children("*","Skeleton3D",true,false)
	var players := actor.find_children("*","AnimationPlayer",true,false)
	assert(skeletons.size() == 1)
	assert(players.size() == 1)
	var rig := skeletons[0] as Skeleton3D
	var player := players[0] as AnimationPlayer
	assert(rig.get_bone_count() == 45)
	for b in rig.get_bone_count():
		assert(String(rig.get_bone_name(b)) == String(rig.get_bone_name(b)).to_lower())
	assert(player.has_animation("idle"))
	assert(player.has_animation("walk"))
	print("GODOT_NATIVE ",rig.get_bone_count()," bones ",player.get_animation_list()," idle duration ",player.get_animation("idle").length," walk duration ",player.get_animation("walk").length)
	for name_ in ["idle","walk"]:
		player.play(name_)
		player.seek(.2,true)
		var p := rig.get_bone_pose_rotation(rig.find_bone("head"))
		player.seek(.6,true)
		var q := rig.get_bone_pose_rotation(rig.find_bone("head"))
		assert(p.angle_to(q) > .001)
	for mi in actor.find_children("*","MeshInstance3D",true,false):
		print("ACTUAL_NATIVE_SURFACES ",mi.mesh.get_surface_count(), " AABB ",mi.mesh.get_aabb())
	actor.queue_free()
	print("GODOT NATIVE QA PASS")
	quit(0)
