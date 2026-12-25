extends SceneTree
var count:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok)
	count+=1
func instance(path:String)->Node3D:
	var gltf:=GLTFDocument.new()
	var state:=GLTFState.new()
	check(gltf.append_from_file(path,state)==OK,"native GLTF append: "+path)
	var actor:=gltf.generate_scene(state)
	root.add_child(actor)
	return actor
func run()->void:
	var base:="res://tarot_04_tyrant_sergeant_cheeks_rigged"
	var actor:=instance(base+".glb")
	var rigs:=actor.find_children("*","Skeleton3D",true,false)
	var players:=actor.find_children("*","AnimationPlayer",true,false)
	check(rigs.size()==1 and players.size()==1,"real skeleton and animation player")
	var rig:=rigs[0] as Skeleton3D
	var player:=players[0] as AnimationPlayer
	check(rig.get_bone_count()==71,"71 articulated avian joints")
	for b in rig.get_bone_count():
		var name_:String=rig.get_bone_name(b)
		check(name_==name_.to_lower(),"lowercase "+name_)
	for side in ["l","r"]:
		for key in ["wing_upper","wing_fore","wing_wrist","primary_01_02","primary_05_02","thigh","shin","hock","foot","toe_hallux","claw_forward_outer","claw_forward_inner","claw_lateral","claw_hallux","jacket_flap","jacket_hem"]:
			check(rig.find_bone(key+"_"+side)>=0,"actual joint: "+key+"_"+side)
	for name_ in ["idle","walk"]:
		check(player.has_animation(name_),"actual native clip "+name_)
		var anim:Animation=player.get_animation(name_)
		player.play(name_)
		player.seek(0.0,true)
		var root_start:=rig.get_bone_pose_position(rig.find_bone("root"))
		var local_start:Array[Quaternion]=[]
		for i in rig.get_bone_count():local_start.append(rig.get_bone_pose_rotation(i))
		player.seek(anim.length*.25,true)
		var head_q:=rig.get_bone_pose_rotation(rig.find_bone("head"))
		var wing_l:=rig.get_bone_pose_rotation(rig.find_bone("wing_upper_l"))
		var toe_l:=rig.get_bone_pose_rotation(rig.find_bone("toe_forward_outer_l"))
		player.seek(anim.length*.75,true)
		check(head_q.angle_to(rig.get_bone_pose_rotation(rig.find_bone("head")))>.001,"animated head "+name_)
		check(wing_l.angle_to(rig.get_bone_pose_rotation(rig.find_bone("wing_upper_l")))>.001,"animated wing "+name_)
		if name_=="walk":
			check(toe_l.angle_to(rig.get_bone_pose_rotation(rig.find_bone("toe_forward_outer_l")))>.001,"animated toe push-off")
		check(root_start.is_equal_approx(rig.get_bone_pose_position(rig.find_bone("root"))),"in place root "+name_)
		player.seek(anim.length,true)
		for i in rig.get_bone_count():
			check(local_start[i].angle_to(rig.get_bone_pose_rotation(i))<.001,"loop endpoint "+name_+" bone "+str(i))
		print("NATIVE_CLIP ",name_," duration ",anim.length," tracks ",anim.get_track_count())
	var total_triangles:=0
	var total_vertices:=0
	for m in actor.find_children("*","MeshInstance3D",true,false):
		var mesh=m.mesh
		for s in mesh.get_surface_count():
			var arr:Array=mesh.surface_get_arrays(s)
			var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
			var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
			var influences:=weights.size()/vertices.size()
			check(influences==4 or influences==8,"native skin influences")
			var zero:=0;var max_error:=0.
			for i in vertices.size():
				var sum:=0.
				for j in influences:sum+=weights[i*influences+j]
				if sum<.0001:zero+=1
				max_error=maxf(max_error,absf(1.-sum))
			check(zero==0 and max_error<.0002,"native normalized skin")
			total_triangles+=indices.size()/3;total_vertices+=vertices.size()
			print("NATIVE_SKIN vertices ",vertices.size()," influences ",influences," zero ",zero," max error ",max_error)
	check(total_triangles==360000,"native triangle count")
	for row in [["spiked_megaphone",78058],["dagger",46548],["display_plaque",45424]]:
		var prop:=instance(base+"_"+row[0]+".glb")
		check(prop.find_children("*","Skeleton3D",true,false).is_empty(),"independent prop not rigged "+str(row[0]))
		var triangles:=0
		for m in prop.find_children("*","MeshInstance3D",true,false):
			for s in m.mesh.get_surface_count():triangles+=m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3
		check(triangles==row[1],"exact source prop triangles "+str(row[0]))
		prop.queue_free()
	print("GODOT NATIVE QA ",count," checks; body ",total_vertices," vertices and ",total_triangles," triangles")
	actor.queue_free()
	quit(0)
