extends SceneTree
## Verify the real imported Carl and harness-yak repaired skin weights and named controls.
## Pose-only QA, no gameplay or campaign changes.
var passed:=0
var failed:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	if ok: passed+=1; print("PASS ",label)
	else: failed+=1; push_error(label)
func rig(p:Node3D)->Skeleton3D: return p.find_children("*","Skeleton3D",true,false)[0]
func part(p:Node3D)->MeshInstance3D: return p.find_children("*","MeshInstance3D",true,false)[0]
func bend(sk:Skeleton3D,name_:String,axis:Vector3,angle:float)->void:
	var i:=sk.find_bone(name_)
	if i<0:push_error("Missing "+name_);return
	var r:=sk.get_bone_global_rest(i).basis.orthonormalized()
	sk.set_bone_pose_rotation(i,sk.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(r.inverse()*axis,deg_to_rad(angle)))
	sk.force_update_all_bone_transforms()
func sample(p:Node3D)->Dictionary:
	var sk:=rig(p);var mi:=part(p);var a:=mi.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var bones:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var matrices:Array[Transform3D]=[];var names:Array[String]=[]
	for i in mi.skin.get_bind_count():
		var s:=sk.find_bone(mi.skin.get_bind_name(i))
		if s<0:s=mi.skin.get_bind_bone(i)
		names.append(sk.get_bone_name(s));matrices.append(sk.get_bone_global_pose(s)*mi.skin.get_bind_pose(i))
	var posed:=PackedVector3Array();posed.resize(v.size());var weights_ok:=true;var count:Dictionary={}
	@warning_ignore("integer_division")
	var width:=bones.size()/v.size()
	var maxrest:=0.
	for t in v.size():
		var point:=Vector3.ZERO;var total:=0.
		for k in width:
			var strength:=w[t*width+k];var id:=bones[t*width+k]
			if strength<.00001:continue
			point+=(matrices[id]*v[t])*strength;total+=strength
			if strength>.04:count[names[id]]=int(count.get(names[id],0))+1
		weights_ok=weights_ok and absf(total-1.)<.001
		posed[t]=point/total if total>0. else v[t]
		maxrest=maxf(maxrest,posed[t].distance_to(v[t]))
	return {"v":v,"posed":posed,"weights_ok":weights_ok,"count":count,"max_rest":maxrest}
func region_delta(data:Dictionary,selection:Callable)->Vector2:
	var maxd:=0.;var mean:=0.;var n:=0
	for i in data.v.size():
		if not selection.call(data.v[i]):continue
		var d:float=data.posed[i].distance_to(data.v[i]);maxd=maxf(maxd,d);mean+=d;n+=1
	return Vector2(mean/maxi(n,1),maxd)
func run()->void:
	for n in ["carl","yak"]:
		var p:Node3D=(load("res://assets/models/folk/"+n+".glb") as PackedScene).instantiate()
		root.add_child(p);p.process_mode=Node.PROCESS_MODE_DISABLED
		var sk:=rig(p);sk.reset_bone_poses();sk.force_update_all_bone_transforms()
		var at:=sample(p)
		check(at.weights_ok and at.max_rest<.0001,n+" skin weights normalize and bind rest matches source vertices")
		var names:=["carl_jaw","carl_tail_mid","carl_tail_tip"] if n=="carl" else ["frontfetlock.L","frontfetlock.R","backfetlock.L","backfetlock.R"]
		for id in names:check(sk.find_bone(id)>=0 and int(at.count.get(id,0))>20,n+" actual weighted "+id)
		if n=="carl":
			bend(sk,"frontupper.L",Vector3.RIGHT,30.)
			var tag:=func(v:Vector3)->bool:return v.x<-.095 and v.x>-.211 and v.y>.596 and v.y<.7801 and v.z>.386 and v.z<.4341
			var d:=region_delta(sample(p),tag)
			check(d.y<.0001,"Carl face tag does not move with front leg")
			sk.reset_bone_poses();bend(sk,"carl_jaw",Vector3.RIGHT,7.)
			var lower:=region_delta(sample(p),func(v:Vector3)->bool:return v.y<.59 and v.z>.56)
			var eyes:=region_delta(sample(p),func(v:Vector3)->bool:return v.y>.68 and v.z>.44)
			check(lower.x>.007 and eyes.y<.0001,"Carl lower muzzle moves without eyes or upper head")
			sk.reset_bone_poses();bend(sk,"carl_tail_mid",Vector3.FORWARD,14.)
			var tip:=region_delta(sample(p),func(v:Vector3)->bool:return v.y<.32 and v.z<-.56)
			check(tip.x>.01,"Carl distal tail visibly articulates")
		else:
			bend(sk,"tail",Vector3.UP,25.)
			var shafts:=region_delta(sample(p),func(v:Vector3)->bool:return v.z<-.75)
			check(shafts.y<.0001,"Yak shafts and far reins do not follow tail")
			sk.reset_bone_poses();bend(sk,"frontfetlock.L",Vector3.RIGHT,12.)
			var hoof:=region_delta(sample(p),func(v:Vector3)->bool:return v.x<-.10 and v.z>.2 and v.y<.075)
			var opposite:=region_delta(sample(p),func(v:Vector3)->bool:return v.x>.02 and v.z>.2 and v.y<.075)
			check(hoof.x>.002 and opposite.y<.0001,"Yak left fore fetlock flexes without influencing right hoof")
		p.free()
	print("QUADRUPED SOURCE RIG: ",passed," passed / ",failed," failed")
	quit(1 if failed else 0)
