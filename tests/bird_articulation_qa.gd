extends SceneTree
## Verify fitted avian controls and actual roles without changing original 16 rest binds.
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
func sample_part(p:Node3D,mi:MeshInstance3D)->Dictionary:
	var sk:=rig(p);var a:=mi.mesh.surface_get_arrays(0)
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
func sample(p:Node3D)->Dictionary:
	var res:Dictionary={"v":PackedVector3Array(),"posed":PackedVector3Array(),"weights_ok":true,"count":{},"max_rest":0.}
	for m:MeshInstance3D in p.find_children("*","MeshInstance3D",true,false):
		if m.skin==null:continue
		var one=sample_part(p,m)
		res.v.append_array(one.v);res.posed.append_array(one.posed);res.weights_ok=res.weights_ok and one.weights_ok;res.max_rest=maxf(res.max_rest,one.max_rest)
		for key in one.count:res.count[key]=int(res.count.get(key,0))+one.count[key]
	return res
func region_delta(data:Dictionary,selection:Callable)->Vector2:
	var maxd:=0.;var mean:=0.;var n:=0
	for i in data.v.size():
		if not selection.call(data.v[i]):continue
		var d:float=data.posed[i].distance_to(data.v[i]);maxd=maxf(maxd,d);mean+=d;n+=1
	return Vector2(mean/maxi(n,1),maxd)
func stress(actor:Node3D,name_:String,axis:Vector3)->bool:
	var sk:=rig(actor)
	var indices:=PackedInt32Array();var offset:=0
	for mi:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if mi.skin==null:continue
		var a=mi.mesh.surface_get_arrays(0);var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for id in ids:indices.append(id+offset)
		offset+=a[Mesh.ARRAY_VERTEX].size()
	var worst:=1.
	for angle:float in [15.,-15.]:
		sk.reset_bone_poses()
		bend(sk,name_,axis,angle)
		var data:=sample(actor)
		for i in range(0,indices.size()-2,3):
			for k in 3:
				var a:=indices[i+k]
				var b:=indices[i+(k+1)%3]
				var old:float=data.v[a].distance_to(data.v[b])
				if old>.008:
					worst=maxf(worst,data.posed[a].distance_to(data.posed[b])/old)
	print("BIRD BEND ",name_," ±15° max ratio=",worst)
	return worst<1.60

func run()->void:
	var args=OS.get_cmdline_user_args();var cache:Array[PackedScene]=[]
	if args.size()>=3:
		for i in 3:
			var model=["cheeks","cheeks_playable_airhorn","chick"][i];var doc=GLTFDocument.new();var state=GLTFState.new();assert(doc.append_from_file(args[i],state)==OK)
			var n=doc.generate_scene(state);var p=PackedScene.new();p.pack(n);n.free();p.take_over_path("res://assets/models/folk/"+model+".glb");cache.append(p)
	for model: String in ["cheeks","cheeks_playable_airhorn","chick"]:
		var actor:Node3D=(load("res://assets/models/folk/"+model+".glb") as PackedScene).instantiate()
		root.add_child(actor);actor.process_mode=Node.PROCESS_MODE_DISABLED
		var sk:=rig(actor);sk.reset_bone_poses();sk.force_update_all_bone_transforms()
		var data:=sample(actor)
		check(data.weights_ok and data.max_rest<.0001,model+" exact rest and normalized native skin")
		check(sk.get_bone_count()==(21 if model=="chick" else 18),model+" fitted avian control count")
		for side: String in ["L","R"]:
			var id:="toe_fan."+side
			var bone:=sk.find_bone(id)
			check(bone>=0 and int(data.count.get(id,0))>25 and sk.get_bone_parent(bone)==sk.find_bone("foot."+side),model+" weighted "+id)
			var sign_:float=-1. if side=="L" else 1.
			sk.reset_bone_poses();bend(sk,id,Vector3.RIGHT,15.)
			var d:=sample(actor)
			var owned:=region_delta(d,func(v:Vector3)->bool:return v.y<.045 and sign_*v.x>.04)
			var other:=region_delta(d,func(v:Vector3)->bool:return v.y>.30 or (v.y<.045 and sign_*v.x<-.04))
			check(owned.y>.004 and other.y<.0002,model+" isolated toe fan "+side)
			check(stress(actor,id,Vector3.RIGHT),model+" toe ±15° strain "+side)
		if model=="chick":
			for id in ["wing_tip.L","wing_tip.R","chick_party_blower"]:
				check(sk.find_bone(id)>=0 and int(data.count.get(id,0))>25,"Baby/squad chick native "+id)
			sk.reset_bone_poses();bend(sk,"foot.L",Vector3.RIGHT,25.)
			var can:=region_delta(sample(actor),func(v:Vector3)->bool:return v.z>.4)
			check(can.y<.0001,"Chick party blower no longer responds to left foot")
			sk.reset_bone_poses();bend(sk,"chick_party_blower",Vector3.RIGHT,9.)
			can=region_delta(sample(actor),func(v:Vector3)->bool:return v.z>.4)
			var eyes:=region_delta(sample(actor),func(v:Vector3)->bool:return v.y>.78)
			check(can.x>.03 and eyes.y<.0001,"Rigid party blower mount independent of upper face")
			check(stress(actor,"chick_party_blower",Vector3.RIGHT),"Chick party blower ±15° strain")
			for side: String in ["L","R"]:
				sk.reset_bone_poses()
				bend(sk,"wing_tip."+side,Vector3.FORWARD,15.)
				var sign_:float=-1. if side=="L" else 1.
				var feather:=region_delta(sample(actor),func(v:Vector3)->bool:return v.x*sign_>.33 and v.y<.64)
				var foot:=region_delta(sample(actor),func(v:Vector3)->bool:return v.y<.08)
				check(feather.y>.006 and foot.y<.0001,"Chick feather tip independent "+side)
				check(stress(actor,"wing_tip."+side,Vector3.FORWARD),"Chick wing tip ±15° strain "+side)
		actor.free()
	var cast:Array=load("res://scripts/folk.gd").CAST
	var boss_def:Dictionary=cast.filter(func(row):return row.name=="Cheeks")[0]
	var boss=load("res://scripts/npc.gd").new().setup(boss_def,null);boss.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(boss)
	check(rig(boss.model).get_bone_count()==18 and boss.anim.has_animation("act"),"Actual Cheeks NPC uses independent original model + act")
	boss.play_act();boss.anim.seek(boss.anim.get_animation("act").length*.42,true)
	var live:=sample(boss.model);check(live.max_rest>.005 and live.max_rest<1.3,"Actual Cheeks NPC authored action moves skin")
	for role in ["chick","camp_chick"]:
		var bird=load("res://scripts/npc.gd").new().setup({"name":"QA Chick","role":role,"model":"chick","height":.45,"at":boss.home+Vector3(2,0,0),"voice":"chick","gait":"waddle","speed":1.8},null)
		bird.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(bird);bird.leader=boss
		bird.extra["slot"]=.7
		var velocity:Vector3=bird._chick(1./60.)
		check(velocity.length()>.1 and rig(bird.model).get_bone_count()==21 and bird.anim.has_animation("act"),"Actual "+role+" keeps leader-follow and original action")
		bird.play_act();bird.anim.seek(bird.anim.get_animation("act").length*.4,true)
		check(sample(bird.model).max_rest>.005,"Actual "+role+" action deforms")
		bird.free()
	boss.free()
	var pet:Node3D=load("res://scripts/pet.gd").new();pet.setup(Characters.named("Cheeks"),"p1_");pet.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(pet)
	check(rig(pet.model).get_bone_count()==18 and pet.model.find_child("CheeksIndependentAirHorn",true,false)!=null,"Actual playable Cheeks retains independent airhorn")
	var baby=load("res://scripts/visual/baby_cheeks_boost.gd").new()
	baby.setup(pet,Vector3.FORWARD,pet.global_position.y);pet.add_child(baby)
	baby.approach(.23)
	check(rig(baby.model).get_bone_count()==21 and baby.motion!=null and baby.anim.has_animation("run"),"Actual Baby leap uses refined chick and authored running pose")
	baby.pop()
	check(baby.popped and baby.feathers.size()==10 and not baby.model.visible,"Actual Baby helper still pops into ten feathers")
	pet.free()
	print("BIRD SOURCE/ROLE QA: ",passed," passed / ",failed," failed");quit(1 if failed else 0)
