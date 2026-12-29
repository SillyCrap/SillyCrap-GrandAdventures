extends SceneTree
## Conservative actual native source influence bounds through all four
## newly authored 60Hz pose sequences (not a contact weapon volume).
func _initialize():call_deferred("run")
func run():
	var BASE="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/"
	var model=(load(BASE+"locomotion/niu_hu_crushing_chasm_locomotion.gltf") as PackedScene).instantiate() as Node3D
	var parent=Node3D.new();root.add_child(parent);parent.add_child(model);model.position.y=.7
	var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var mesh=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var skin=mesh.skin
	var lib=load(BASE+"motion_review/niu_combat_motion_review.tres") as AnimationLibrary
	ap.add_animation_library("NiuhuReview",lib)
	var boxes:Array[AABB]=[];var filled:Array[bool]=[];var bind_bones:Array[int]=[];var binds:Array[Transform3D]=[]
	for i:int in skin.get_bind_count():
		boxes.append(AABB());filled.append(false)
		var bone:int=skin.get_bind_bone(i)
		if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
		if bone<0:quit(1);return
		bind_bones.append(bone);binds.append(skin.get_bind_pose(i))
	var vertices=0;var sum_error=0.
	for sf:int in mesh.mesh.get_surface_count():
		var arr=mesh.mesh.surface_get_arrays(sf);var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=arr[Mesh.ARRAY_BONES]
		var stride:int=w.size()/v.size()
		for n:int in v.size():
			var sum=0.
			for k:int in stride:
				var weight:float=w[n*stride+k];sum+=weight
				if weight<=.0000001:continue
				var index:int=j[n*stride+k]
				var p:Vector3=binds[index]*v[n]
				boxes[index]=boxes[index].expand(p) if filled[index] else AABB(p,Vector3.ZERO);filled[index]=true
			sum_error=maxf(sum_error,absf(sum-1.))
		vertices+=v.size()
	var samples=0;var sweep=AABB();var first=true
	for name:String in lib.get_animation_list():
		var clip="NiuhuReview/"+name;var duration=ap.get_animation(clip).length
		var role_box=AABB();var role_first=true
		for frame:int in range(ceili(duration*60.)+1):
			ap.play(clip);ap.seek(minf(frame/60.,duration),true);ap.pause();sk.force_update_all_bone_transforms()
			for index:int in boxes.size():
				if not filled[index]:continue
				var bound:AABB=(sk.global_transform*sk.get_bone_global_pose(bind_bones[index]))*boxes[index]
				role_box=bound if role_first else role_box.merge(bound);role_first=false
			samples+=1
		sweep=role_box if first else sweep.merge(role_box);first=false
		print("NATIVE NEW MOTION CONSERVATIVE ROLE ",clip," swept ",role_box)
	var extent=Vector2(maxf(absf(sweep.position.x),absf(sweep.end.x)),maxf(absf(sweep.position.z),absf(sweep.end.z)))
	var radius=extent.length()+.25;var height=maxf(sweep.end.y+.25,2.)
	print("NATIVE NEW MOTION ENVELOPE ",sweep," samples ",samples," vertices ",vertices," weights sum max error ",sum_error," reserve radius ",radius," height ",height)
	var okay=vertices==138627 and samples>=330 and sum_error<.00015 and radius<=1.912606 and height<=2.009409
	print("NIU AUTHORED MOTION CONSERVATIVE ENVELOPE ",("PASS" if okay else "FAIL")," actual dense-source weighted bound + 25cm margin vs prior native reserve")
	parent.queue_free();await process_frame
	quit(0 if okay else 1)
