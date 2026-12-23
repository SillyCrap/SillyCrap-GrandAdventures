extends SceneTree
## Native anatomical ear tests on actual playable heroes; no gameplay rules changed.
## Pose-only QA, no gameplay or campaign changes.
var passed:=0
var failed:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	if ok: passed+=1; print("PASS ",label)
	else: failed+=1; push_error(label)
func rig(p:Node3D)->Skeleton3D: return p.find_children("*","Skeleton3D",true,false)[0]
func part(p:Node3D)->MeshInstance3D:
	var sk:=rig(p)
	for m:MeshInstance3D in p.find_children("*","MeshInstance3D",true,false):
		if m.skin!=null and m.get_node_or_null(m.skeleton)==sk and m.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]!=null:
			return m
	return null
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
	return {"v":v,"posed":posed,"weights_ok":weights_ok,"count":count,"max_rest":maxrest,"bones":bones,"weights":w,"names":names,"width":width}
func region_delta(data:Dictionary,selection:Callable)->Vector2:
	var maxd:=0.;var mean:=0.;var n:=0
	for i in data.v.size():
		if not selection.call(data.v[i]):continue
		var d:float=data.posed[i].distance_to(data.v[i]);maxd=maxf(maxd,d);mean+=d;n+=1
	return Vector2(mean/maxi(n,1),maxd)
func measure_ear(actor:Node3D,id:String)->Dictionary:
	var sk:=rig(actor)
	var indices:PackedInt32Array=part(actor).mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var max_moved:=0.
	var max_unrelated:=0.
	var max_strain:=1.
	for angle:float in [15.,-15.]:
		sk.reset_bone_poses()
		bend(sk,id,Vector3.FORWARD,angle)
		var data:=sample(actor)
		var affected:=0
		for i in data.v.size():
			var strength:=0.
			for k in data.width:
				var ni:int=data.bones[i*data.width+k]
				var name_:String=data.names[ni]
				if name_==id or (id.begins_with("ear.") and name_=="ear_tip."+id.get_slice(".",1)):
					strength+=data.weights[i*data.width+k]
			var displacement:float=data.v[i].distance_to(data.posed[i])
			if strength>.04:
				affected+=1;max_moved=maxf(max_moved,displacement)
			elif strength<.00001:
				max_unrelated=maxf(max_unrelated,displacement)
		for i in range(0,indices.size()-2,3):
			for k in 3:
				var a:=indices[i+k];var b:=indices[i+(k+1)%3]
				var before:float=data.v[a].distance_to(data.v[b])
				if before>.008:
					max_strain=maxf(max_strain,data.posed[a].distance_to(data.posed[b])/before)
		print("EAR | ",id," ",angle," degrees ",affected," weighted native points")
	return {"moved":max_moved,"unrelated":max_unrelated,"strain":max_strain}
func run()->void:
	for name_:String in ["Stiffles","Larry"]:
		var actor:Node3D=load("res://scripts/pet.gd").new()
		actor.setup(Characters.named(name_),"p1_")
		actor.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(actor)
		var sk:=rig(actor.model)
		sk.reset_bone_poses();sk.force_update_all_bone_transforms()
		var original:=sample(actor.model)
		check(original.weights_ok and original.max_rest<.0002,name_+" actual source exact normalized bind")
		check(sk.get_bone_count()==(31 if name_=="Stiffles" else 32),name_+" fitted independent ear anatomy")
		var ids:Array=["ear.L","ear.R"]
		if name_=="Larry":ids.append_array(["ear_tip.L","ear_tip.R"])
		for id:String in ids:
			var bone:=sk.find_bone(id)
			var parent:=sk.find_bone("head" if id.begins_with("ear.") else "ear."+id.get_slice(".",1))
			check(bone>=0 and parent>=0 and sk.get_bone_parent(bone)==parent and int(original.count.get(id,0))>25,name_+" weighted "+id+" cartilage")
			var result:=measure_ear(actor.model,id)
			print("EAR native ",name_," ",id," moved=",result.moved," unrelated=",result.unrelated," peak ratio=",result.strain)
			check(result.moved>.005 and result.unrelated<.0002,name_+" "+id+" moves ear only, not opposite eye/hat/mouth/prop")
			check(result.strain<1.60,name_+" "+id+" both-direction ±15° skin stress")
		sk.reset_bone_poses()
		check(sk.find_bone("jaw")>=0 and sk.find_bone("tongue_3")>=0,name_+" original jaw and segmented tongue retained")
		var rig_node=actor.get("rig")
		check(rig_node!=null and rig_node.spring_count()==3,name_+" existing tail/tongue/bell or mug spring count retained")
		check(sk.find_bone("bell" if name_=="Stiffles" else "mug")>=0,name_+" original independent bell/mug control")
		if name_=="Larry":
			check(actor.model.find_child("LarryBlink",true,false)!=null,"Larry actual independent blink retained")
			check(actor.model.find_child("LarryDetachedScarf",true,false)!=null,"Larry separate original scarf retained")
		actor.free()
	print("HERO EAR QA: ",passed," passed / ",failed," failed");quit(1 if failed else 0)
