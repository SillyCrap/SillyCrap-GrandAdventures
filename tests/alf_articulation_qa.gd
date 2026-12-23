extends SceneTree
## Verify Alf source and his separate guitar-free body use the same weighted anatomical controls.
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
	var p:Node3D=(load("res://assets/models/folk/alf.glb") as PackedScene).instantiate()
	root.add_child(p);p.process_mode=Node.PROCESS_MODE_DISABLED
	var sk:=rig(p);sk.reset_bone_poses();sk.force_update_all_bone_transforms()
	var at:=sample(p)
	check(at.weights_ok and at.max_rest<.0001,"Alf source weights normalized and unchanged bind pose")
	var names:=["frontfetlock.L","frontfetlock.R","backfetlock.L","backfetlock.R","alf_ear.L","alf_ear.R","alf_jaw","alf_tail_tuft"]
	for id in names:check(sk.find_bone(id)>=0 and int(at.count.get(id,0))>20,"Alf actual weighted "+id)
	bend(sk,"alf_ear.L",Vector3.FORWARD,15.)
	var left:=region_delta(sample(p),func(v:Vector3)->bool:return v.x<-.045 and v.y>.955)
	var right:=region_delta(sample(p),func(v:Vector3)->bool:return v.x>.075 and v.y>.955)
	check(left.x>.006 and right.y<.0001,"Alf left ear articulation isolated from right ear")
	sk.reset_bone_poses();bend(sk,"alf_jaw",Vector3.RIGHT,7.)
	var muzzle:=region_delta(sample(p),func(v:Vector3)->bool:return v.y<.718 and v.z>.325)
	var glasses:=region_delta(sample(p),func(v:Vector3)->bool:return v.y>.80 and v.z>.25)
	check(muzzle.x>.002 and glasses.y<.0001,"Alf lower muzzle moves without glasses or forehead")
	sk.reset_bone_poses();bend(sk,"backfetlock.L",Vector3.RIGHT,12.)
	var left_hoof:=region_delta(sample(p),func(v:Vector3)->bool:return v.x<-.13 and v.z<-.10 and v.y<.075)
	var other_hoof:=region_delta(sample(p),func(v:Vector3)->bool:return v.x>-.10 and v.z<-.10 and v.y<.075)
	check(left_hoof.x>.003 and other_hoof.y<.0001,"Alf real left hind hoof articulates without neighboring hoof")
	sk.reset_bone_poses();bend(sk,"alf_tail_tuft",Vector3.UP,15.)
	var tuft:=region_delta(sample(p),func(v:Vector3)->bool:return v.z<-.35 and v.y>.45)
	var shoulders:=region_delta(sample(p),func(v:Vector3)->bool:return v.z>.0 and v.y>.25)
	check(tuft.x>.005 and shoulders.y<.0001,"Alf short tuft articulates without torso distortion")
	sk.reset_bone_poses();sk.force_update_all_bone_transforms()
	part(p).mesh=load("res://animations/alf_noguitar.res") as ArrayMesh
	var cleaned:=sample(p)
	check(cleaned.weights_ok and cleaned.max_rest<.0001,"Guitar-free source retains exact bind and normalized skin")
	for id in names:check(int(cleaned.count.get(id,0))>20,"Guitar-free body retains "+id)
	p.free();print("ALF ARTICULATION: ",passed," passed / ",failed," failed");quit(1 if failed else 0)
