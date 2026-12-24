extends SceneTree
const BASE="res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/"
const PATH=BASE+"rig/thunderhorn_bellwraith_motion.gltf"
const CLIPS=["Thunderhorn — Heavy Vigil","Thunderhorn — Warning Stomp","Thunderhorn — Horn Sweep","Thunderhorn — Ram Recoil","Thunderhorn — Yielding Kneel"]
const KEEP=["Thunderhorn — Idle Vigil","Thunderhorn — Listening Preview"]
const HOOVES=["fore_near_hoof","fore_far_hoof","hind_near_hoof","hind_far_hoof"]
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
	if ok:passed+=1
	else:failed+=1
	print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:run.call_deferred()
func spans(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
	var out:Array[Transform3D]=[]
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i)
		if b<0:b=sk.find_bone(skin.get_bind_name(i))
		out.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
	return out
func vertices(v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,mats:Array[Transform3D],stride:int,xf:Transform3D)->PackedVector3Array:
	var out:=PackedVector3Array();out.resize(v.size())
	for i in v.size():
		var q:=Vector3.ZERO
		for k in stride:
			if w[i*stride+k]>.0000001:q+=(mats[j[i*stride+k]]*v[i])*w[i*stride+k]
		out[i]=xf*q
	return out
func edge_audit(bind:PackedVector3Array,p:PackedVector3Array,inds:PackedInt32Array)->Dictionary:
	var peak:=0.;var small:=0;var physical:=0
	for a in range(0,inds.size(),3):
		for k in 3:
			var i:=inds[a+k];var j:=inds[a+(k+1)%3]
			var length:=bind[i].distance_to(bind[j])
			if length<.002:continue
			var new_len:=p[i].distance_to(p[j]);var ratio:=new_len/length
			peak=maxf(peak,ratio)
			if ratio>1.6:
				small+=1
				if new_len-length>.009:physical+=1
	return {"peak":peak,"short":small,"physical":physical}
func pose(ap:AnimationPlayer,sk:Skeleton3D,clip:String,t:float)->void:
	ap.play(clip,0.);ap.advance(0.0);ap.seek(t,true);ap.advance(0.0);sk.force_update_all_bone_transforms()
func run()->void:
	var orig:=load(BASE+"thunderhorn_bellwraith.gltf") as PackedScene
	var pack:=load(PATH) as PackedScene
	check(orig!=null and pack!=null,"actual untouched static and motion-native scenes both import")
	if orig==null or pack==null:quit(1);return
	var old:=orig.instantiate() as Node3D;var node:=pack.instantiate() as Node3D;root.add_child(old);root.add_child(node)
	var mi:=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var src:=old.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var sk:=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap:=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	check(sk.get_bone_count()==24 and mi.skin.get_bind_count()==24,"actual original 24-joint ram anatomy retained")
	var a:=mi.mesh.surface_get_arrays(0);var b:=src.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var stride:=int(w.size()/v.size())
	check(inds.size()==b[Mesh.ARRAY_INDEX].size() and inds.size()/3==179826 and stride==8,"exact source triangle count and native eight-weight skin")
	var mat:=mi.mesh.surface_get_material(0) as StandardMaterial3D;var origmat:=src.mesh.surface_get_material(0) as StandardMaterial3D
	check(mat.albedo_texture.resource_path==origmat.albedo_texture.resource_path and mat.albedo_texture.get_size()==Vector2(2048,2048),"same original high-resolution material and texture")
	var xf:=mi.global_transform;var bind:=PackedVector3Array();bind.resize(v.size())
	var normerr:=0.
	for i in v.size():
		bind[i]=xf*v[i]
		var total:=0.
		for k in stride:total+=w[i*stride+k]
		normerr=maxf(normerr,absf(total-1.))
	check(normerr<.0002,"native normalized skin "+str(normerr))
	var feet:Array[PackedInt32Array]=[];var source_floor:=INF
	for n in HOOVES:
		var bone:=sk.find_bone(n);var bind_ids:=PackedInt32Array()
		for q in mi.skin.get_bind_count():
			if mi.skin.get_bind_bone(q)==bone or mi.skin.get_bind_name(q)==n:bind_ids.append(q)
		var candidates:=PackedInt32Array();var min_y:=INF
		for i in v.size():
			var weight:=0.
			for k in stride:
				if bind_ids.has(j[i*stride+k]):weight+=w[i*stride+k]
			if weight>.5:candidates.append(i);min_y=minf(min_y,bind[i].y)
		var sole:=PackedInt32Array()
		for i in candidates:
			if bind[i].y<min_y+.03:sole.append(i)
		feet.append(sole);source_floor=minf(source_floor,min_y)
		check(sole.size()>50,"actual source "+n+" sole vertices "+str(sole.size()))
	for name_ in KEEP+CLIPS:check(ap.has_animation(name_),"native preserved/added clip "+str(name_))
	pose(ap,sk,KEEP[0],0.0)
	var neutral:=vertices(v,w,j,spans(sk,mi.skin),stride,xf);var binderr:=0.
	for i in v.size():binderr=maxf(binderr,neutral[i].distance_to(bind[i]))
	check(binderr<.0003,"unchanged source inverse bind at original clip rest, error "+str(binderr))
	pose(ap,sk,CLIPS[0],0.)
	var grounded:=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
	var baseline:Array[float]=[]
	for sole in feet:
		var y:=INF
		for i in sole:y=minf(y,grounded[i].y)
		baseline.append(y)
	check(baseline.max()-baseline.min()<.012,"native corrected all four source hoof ground heights "+str(baseline))
	for name_ in CLIPS:
		var length:=ap.get_animation(name_).length
		var samples: Array[float]=[0.,length*.23,length*.48,length*.72,length]
		if name_==CLIPS[1]:samples.append(.76);samples.append(.94)
		var motion:=0.;var severe:=0;var peak:=0.;var lift:=0.;var planted:=0.;var floor_penetration:=0.
		for t in samples:
			pose(ap,sk,name_,t)
			var out:=vertices(v,w,j,spans(sk,mi.skin),stride,xf)
			var edge:=edge_audit(bind,out,inds);severe+=int(edge.physical);peak=maxf(peak,float(edge.peak))
			for ii in out.size():motion=maxf(motion,out[ii].distance_to(grounded[ii]))
			for k in feet.size():
				var lowest:=INF;var drift:=0.
				for ii in feet[k]:
					lowest=minf(lowest,out[ii].y)
					drift+=Vector2(out[ii].x-grounded[ii].x,out[ii].z-grounded[ii].z).length()
				floor_penetration=maxf(floor_penetration,baseline[k]-lowest)
				if k==0 and name_==CLIPS[1]:lift=maxf(lift,lowest-baseline[k])
				else:planted=maxf(planted,drift/feet[k].size())
		check(severe==0,name_+" actual native no >1.6x/>9mm edges; peak "+str(peak))
		check(motion>.025,name_+" real dynamic body/leg change beyond grounded stance "+str(motion))
		check(planted<.025 and floor_penetration<.025,name_+" planted source sole motion/penetration bounds "+str([planted,floor_penetration]))
		if name_==CLIPS[1]:check(lift>.07 and lift<.16,"warning stomp actual lifted fore hoof "+str(lift))
		if name_==CLIPS[2]:check(motion>.20,"horn sweep meaningful actual source movement "+str(motion))
		if name_==CLIPS[4]:check(motion>.13,"yielding hold meaningful actual source movement "+str(motion))
	node.queue_free();old.queue_free();await process_frame;await process_frame
	print("THUNDERHORN_MOTION_NATIVE_QA ",passed,"/",passed+failed)
	quit(1 if failed else 0)
