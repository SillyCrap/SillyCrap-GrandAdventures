extends SceneTree
var passed := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
	if ok:
		passed+=1;print("PASS ",label)
	else:
		failures+=1;push_error(label)
func find_type(n:Node,kind:String)->Node:
	if n.is_class(kind): return n
	for c in n.get_children():
		var got:=find_type(c,kind)
		if got:return got
	return null
func run():
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var path:=ProjectSettings.globalize_path("res://../tarot_07_cinder_draught_casey_rigged.glb")
	var result:=doc.append_from_file(path,state)
	check(result==OK,"native GLB loader")
	if result!=OK:quit(1);return
	var scene:=doc.generate_scene(state)
	root.add_child(scene)
	var sk:=find_type(scene,"Skeleton3D") as Skeleton3D
	var ap:=find_type(scene,"AnimationPlayer") as AnimationPlayer
	var mesh:=find_type(scene,"MeshInstance3D") as MeshInstance3D
	check(sk!=null and ap!=null and mesh!=null,"real native Skeleton3D, AnimationPlayer and mesh")
	if not sk or not ap or not mesh:quit(1);return
	print("BONES ",sk.get_bone_count())
	check(sk.get_bone_count()>=45,"anatomical articulation")
	for b in ["pelvis","neck_03","head","ear_l","ear_r","tail_04","front_scapula_l","front_forearm_l","front_hoof_r","back_thigh_l","back_shin_r","back_hoof_l","rein_02_l","mane_03","tack_hang_r"]:
		check(sk.find_bone(b)>=0,"bone "+b)
	check(ap.has_animation("idle") and ap.has_animation("walk"),"exact action names")
	var anims=ap.get_animation_list()
	print("ANIMATIONS ",anims)
	for key in ["idle","walk"]:
		var a:=ap.get_animation(key)
		var expected:=59.0/30.0 if key=="idle" else 29.0/30.0
		check(absf(a.length-expected)<0.04,"correct exported frame range "+key)
		ap.play(key)
		ap.seek(0.0,true)
		var first:=sk.get_bone_pose(sk.find_bone("pelvis"))
		ap.seek(a.length*.27,true)
		var middle:=sk.get_bone_pose(sk.find_bone("pelvis"))
		check(first!=middle,"changing actual native pelvis pose "+key)
		ap.seek(a.length,true)
		var last:=sk.get_bone_pose(sk.find_bone("pelvis"))
		check(first.is_equal_approx(last),"native loop endpoint "+key)
	var count:=0
	var zero:=0
	var maxerr:=0.0
	for i in mesh.mesh.get_surface_count():
		var arrays:=mesh.mesh.surface_get_arrays(i)
		var v=arrays[Mesh.ARRAY_VERTEX]
		var w=arrays[Mesh.ARRAY_WEIGHTS]
		if v.size()==0 or w.size()==0:continue
		var stride:int=w.size()/v.size()
		print("INFLUENCES ",stride)
		for j in v.size():
			var total:=0.0
			for k in stride:total+=w[j*stride+k]
			if total<0.0001:zero+=1
			maxerr=maxf(maxerr,absf(total-1))
		count+=v.size()
	check(count>0 and zero==0 and maxerr<0.001,"actual native normalized skin weights")
	print("VERTICES ",count," ZERO ",zero," MAXERR ",maxerr)
	print("NATIVE TAROT07 QA ",passed," pass / ",failures," fail")
	quit(failures)
