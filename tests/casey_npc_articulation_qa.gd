extends SceneTree
## Verify base NPC Casey without changing the playable overdrive rig or stock 14 rest parents.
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
	var p:Node3D=(load("res://assets/models/folk/casey.glb") as PackedScene).instantiate();root.add_child(p);p.process_mode=Node.PROCESS_MODE_DISABLED
	var sk:=rig(p);sk.reset_bone_poses();sk.force_update_all_bone_transforms()
	var d:=sample(p)
	check(d.weights_ok and d.max_rest<.0001,"Base Casey bind rest exact and all weights normalized")
	check(sk.get_bone_count()==25,"25 base NPC bones, no playable overdrive replacement")
	for id in ["frontfetlock.L","fronthoof.L","frontfetlock.R","fronthoof.R","backfetlock.L","backhoof.L","backfetlock.R","backhoof.R","casey_npc_jaw","casey_npc_tail_mid","casey_npc_tail_tip"]:
		check(sk.find_bone(id)>=0 and int(d.count.get(id,0))>20,"Base Casey native weighted "+id)
	bend(sk,"frontfetlock.R",Vector3.RIGHT,12.)
	var hoof:=region_delta(sample(p),func(v:Vector3)->bool:return v.x>.018 and v.z>.17 and v.y<.095)
	var opposite:=region_delta(sample(p),func(v:Vector3)->bool:return v.x<-.015 and v.z>.08 and v.y<.095)
	check(hoof.x>.003 and opposite.y<.0001,"Casey's asymmetrically planted fore hoof pivots independently")
	sk.reset_bone_poses();bend(sk,"casey_npc_jaw",Vector3.RIGHT,8.)
	var lip:=region_delta(sample(p),func(v:Vector3)->bool:return v.z>.50 and v.y<.63)
	var cap:=region_delta(sample(p),func(v:Vector3)->bool:return v.y>.81)
	check(lip.x>.002 and cap.y<.0001,"NPC Casey jaw moves without hat or upper head")
	sk.reset_bone_poses();bend(sk,"casey_npc_tail_mid",Vector3.UP,18.)
	var tail:=region_delta(sample(p),func(v:Vector3)->bool:return v.y<.40 and v.z<-.48)
	var saddle:=region_delta(sample(p),func(v:Vector3)->bool:return v.y>.60 and v.z>-.35)
	check(tail.x>.012 and saddle.y<.0001,"NPC Casey distal tail independent from saddle")
	p.free()
	var cast: Array=load("res://scripts/folk.gd").CAST
	var def:Dictionary=cast.filter(func(row):return row.name=="Casey")[0]
	var npc=load("res://scripts/npc.gd").new().setup(def,null);npc.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(npc)
	var npc_sk:=rig(npc.model)
	check(npc_sk.get_bone_count()==25 and npc.anim.get_animation("walk").resource_path.ends_with("casey.res"),"Actual NPC uses repaired base model and original baked stagger/walk")
	npc.anim.play("walk");npc.anim.seek(npc.anim.get_animation("walk").length*.4,true);npc_sk.force_update_all_bone_transforms()
	var live:=sample(npc.model)
	check(live.weights_ok and live.max_rest>.02 and live.max_rest<.7,"Actual NPC walk moves skinned vertices within body bounds")
	var booze=load("res://scripts/props/booze.gd").new().build(npc);booze.scripted=true;booze.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(booze)
	check(booze.owner_npc==npc and booze.skel==npc_sk and booze.head==npc_sk.find_bone("head") and not booze.saddle_mount and not booze.native_saddle_shell,"NPC retains own actual rope bottle attachment, not player's saddle variant")
	var collider:Transform3D=npc.col.transform;booze.flip()
	for i in 200:booze._process(1./60.)
	check(booze.drinks==1 and booze.trick.is_empty() and npc.col.transform.is_equal_approx(collider),"NPC rope swing, drink and fall complete without changing collider")
	booze.free();npc.free();print("CASEY NPC SOURCE: ",passed," passed / ",failed," failed");quit(1 if failed else 0)
