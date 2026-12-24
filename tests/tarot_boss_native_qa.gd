extends SceneTree
const CATALOG := preload("res://scripts/tarot_boss_catalog.gd")
var passed := 0
var failed := 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool,label: String) -> void:
	if ok: passed+=1
	else:
		failed+=1
		push_error(label)
func _run() -> void:
	check(CATALOG.source_for(16).is_empty(),"missing Tarot 16 remains absent")
	check(CATALOG.source_for(0).is_empty(),"final #0 reward is not boss")
	check(CATALOG.source_for(1).role=="tarot_dimension_superboss" and CATALOG.source_for(2).role=="tarot_dimension_superboss","boss roles separate")
	check(CATALOG.source_for(1).asset_id!=CATALOG.source_for(2).asset_id,"unique stable IDs")
	for card in [1,2]:
		var item:=CATALOG.source_for(card)
		var packed:=load(item.path) as PackedScene
		check(packed!=null,"native scene loaded "+item.asset_id)
		if packed==null: continue
		var node:=packed.instantiate()
		root.add_child(node)
		var meshes:=node.find_children("*","MeshInstance3D",true,false)
		var skeletons:=node.find_children("*","Skeleton3D",true,false)
		var players:=node.find_children("*","AnimationPlayer",true,false)
		check(meshes.size()>=1,"mesh present "+item.asset_id)
		check(skeletons.size()==1,"skeleton present "+item.asset_id)
		check(players.size()>=1,"animation player present "+item.asset_id)
		for mesh_inst in meshes:
			var mesh: Mesh=mesh_inst.mesh
			if mesh==null:continue
			check(mesh.get_surface_count()>0,"surface present")
			var triangle_count:=0
			for surface in range(mesh.get_surface_count()):
				var arr:=mesh.surface_get_arrays(surface)
				var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
				triangle_count+=indices.size()/3
				var vertices: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
				var weights: PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
				var joints: PackedInt32Array=arr[Mesh.ARRAY_BONES]
				check(weights.size()==vertices.size()*8 and joints.size()==weights.size(),"all 8 native skin influences retained")
				var valid_weights:=true
				if weights.size()==vertices.size()*8:
					for vi in range(vertices.size()):
						var total_weight:=0.0
						for w in range(8):
							var weight:=weights[vi*8+w]
							if not is_finite(weight) or weight<0.0 or joints[vi*8+w]<0 or joints[vi*8+w]>=(32 if card==1 else 49):
								valid_weights=false
							total_weight+=weight
						if abs(total_weight-1.0)>.005: valid_weights=false
				else: valid_weights=false
				check(valid_weights,"finite normalized native skin weights")
				var material:=mesh.surface_get_material(surface) as StandardMaterial3D
				check(material!=null and material.albedo_texture!=null,"original material texture")
				if material!=null and material.albedo_texture!=null:
					check(material.albedo_texture.get_width()==2048 and material.albedo_texture.get_height()==2048,"full original texture resolution")
					check(material.albedo_texture.get_image().has_mipmaps(),"native texture mipmaps")
			check(triangle_count==(179830 if card==1 else 179978),"exact validated high-detail surface "+str(triangle_count))
		for skel in skeletons:
			check(skel.get_bone_count()==(32 if card==1 else 49),"exact anatomical joint controls")
		for ap in players:
			check(ap.get_animation_list().size()>=2,"more than one animation")
			for anim in ap.get_animation_list():
				if anim=="RESET":continue
				var clip: Animation=ap.get_animation(anim)
				check(clip.length>0.0 and clip.get_track_count()>0,"native motion clip "+anim)
				if skeletons.size()==1:
					var skel: Skeleton3D=skeletons[0]
					ap.play(anim)
					ap.seek(0.0,true)
					var before: Array[Quaternion]=[]
					for bone in range(skel.get_bone_count()):
						before.append(skel.get_bone_pose_rotation(bone))
					ap.seek(clip.length*.35,true)
					var moved:=false
					for bone in range(skel.get_bone_count()):
						if before[bone].angle_to(skel.get_bone_pose_rotation(bone))>.006:
							moved=true
					check(moved,"actual native skeleton pose changes "+anim)
					ap.stop()
		if card==2 and skeletons.size()==1 and players.size()>=1:
			var skel: Skeleton3D=skeletons[0]
			var ap: AnimationPlayer=players[0]
			var jaw_ids: Array[int]=[]
			for side in ["L","R"]:
				for j in range(1,4):
					var name: String="Serpent%d.%sJaw"%[j,side]
					var parent: String="Serpent%d.%sHead"%[j,side]
					var id:=skel.find_bone(name)
					check(id>=0,"native fitted jaw exists "+name)
					if id>=0:
						jaw_ids.append(id)
						check(skel.get_bone_name(skel.get_bone_parent(id))==parent,"correct native parent "+name)
			check(skel.find_bone("Serpent4.LJaw")==-1 and skel.find_bone("Serpent4.RJaw")==-1 and skel.find_bone("CrownJaw.L")==-1,"no invented closed/curl jaws")
			var expression: String="Snake_Jaw_Fan_Expression_Preview"
			check(ap.has_animation(expression),"native separate jaw expression")
			if ap.has_animation(expression):
				ap.play(expression);ap.seek(0.0,true)
				var initial: Array[Quaternion]=[]
				for id in range(skel.get_bone_count()):initial.append(skel.get_bone_pose_rotation(id))
				var moved: Dictionary={}
				var old_motion:=0.0
				for frame in range(1,42):
					ap.seek(ap.get_animation(expression).length*float(frame)/42.0,true)
					for id in range(skel.get_bone_count()):
						var a:=initial[id].angle_to(skel.get_bone_pose_rotation(id))
						if id in jaw_ids:moved[id]=maxf(float(moved.get(id,0.0)),a)
						else:old_motion=maxf(old_motion,a)
				for id in jaw_ids:
					check(float(moved.get(id,0.0))>.006,"actual independent native jaw rotation "+skel.get_bone_name(id))
				check(old_motion<.002,"jaw-only clip leaves all old joints still")
				ap.stop()
		node.free()
	print("Tarot boss native import: ",passed," PASS; ",failed," FAIL")
	quit(1 if failed else 0)
