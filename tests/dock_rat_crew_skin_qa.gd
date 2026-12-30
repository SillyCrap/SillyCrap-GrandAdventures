extends SceneTree
const CREW:=preload("res://scripts/world/dock_rat_crew.gd")
var failures:=0
var passes:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->void:
	if ok:passes+=1;print("PASS ",label)
	else:failures+=1;push_error("FAIL "+label)
func data(actor:Node3D)->Dictionary:
	var sk:Skeleton3D=actor.rig
	var mi:MeshInstance3D=actor.model.find_children("*","MeshInstance3D",true,false)[0]
	var arrays:=mi.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var tris:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var stride:=int(joints.size()/verts.size())
	var bind_names:Array[String]=[]
	var bind_ids:Array[int]=[]
	for b in mi.skin.get_bind_count():
		var id:=sk.find_bone(mi.skin.get_bind_name(b))
		if id<0:id=mi.skin.get_bind_bone(b)
		bind_names.append(str(sk.get_bone_name(id)))
		bind_ids.append(id)
	var role:=PackedInt32Array()
	role.resize(verts.size())
	for i in verts.size():
		var left:=0.0
		var right:=0.0
		var sole:=0.0
		for k in stride:
			var name_:=bind_names[joints[i*stride+k]]
			if name_.begins_with("wrist.L") or name_.begins_with("paw_digits.L"):left+=weights[i*stride+k]
			if name_.begins_with("wrist.R") or name_.begins_with("paw_digits.R"):right+=weights[i*stride+k]
			if name_.begins_with("foot.") or name_.begins_with("toe_pad."):sole+=weights[i*stride+k]
		if left>.5:role[i]=1
		elif right>.5:role[i]=2
		elif sole>.7:role[i]=3
	var edges=[]
	var seen:Dictionary={}
	for i in range(0,tris.size(),3):
		for k in 3:
			var u:=mini(tris[i+k],tris[i+(k+1)%3])
			var v:=maxi(tris[i+k],tris[i+(k+1)%3])
			var key:=Vector2i(u,v)
			if seen.has(key):continue
			seen[key]=true
			var l:=verts[u].distance_to(verts[v])
			if l>.003:edges.append([u,v,l])
	return {"mi":mi,"v":verts,"j":joints,"w":weights,"stride":stride,"bind_ids":bind_ids,"role":role,"edge":edges}
func skin(actor:Node3D,d:Dictionary)->PackedVector3Array:
	var sk:Skeleton3D=actor.rig
	sk.force_update_all_bone_transforms()
	var transforms:Array[Transform3D]=[]
	for b in d.bind_ids.size():
		transforms.append(sk.get_bone_global_pose(d.bind_ids[b])*d.mi.skin.get_bind_pose(b))
	var out:=PackedVector3Array()
	out.resize(d.v.size())
	for i in d.v.size():
		var p:=Vector3.ZERO
		for j in d.stride:
			var w:float=d.w[i*d.stride+j]
			if w>0.0:p+=(transforms[d.j[i*d.stride+j]]*d.v[i])*w
		out[i]=actor.to_local(sk.to_global(p))
	return out
func run()->void:
	var w:=Node3D.new()
	root.add_child(w)
	var rat=CREW.DockHand.new()
	rat.job=0
	ck(rat.mount(),"real adult rat and original rope mesh load")
	w.add_child(rat)
	var signaler=CREW.DockHand.new()
	signaler.job=1
	ck(signaler.mount(),"real adult rat signaler loads")
	w.add_child(signaler)
	var boat:=Node3D.new()
	w.add_child(boat)
	boat.position=Vector3(0,5,20)
	var datum:=data(rat)
	var datum2:=data(signaler)
	rat.rig.reset_bone_poses()
	signaler.rig.reset_bone_poses()
	var baseline:=skin(rat,datum)
	var baseline2:=skin(signaler,datum2)
	var hand_gap:=Vector2.ZERO
	var hand_count:=Vector2i.ZERO
	var foot_floor:=INF
	var stretch:=0.0
	var large:=0
	var signal_stretch:=0.0
	var signal_large:=0
	for i in 175:
		var t:=float(i)/60.0
		var phase:=CREW.WAIT if i<70 or i>139 else CREW.APPROACH
		rat.pose(1./60.,phase,boat,t)
		signaler.pose(1./60.,phase,boat,t)
		if i % 5 != 0:continue
		var p:=skin(rat,datum)
		var q:=skin(signaler,datum2)
		var g:=Vector2(INF,INF)
		for j in p.size():
			var role:int=datum.role[j]
			if role==1:
				g.x=minf(g.x,p[j].distance_to(rat.grip("L")))
				hand_count.x+=1
			elif role==2:
				g.y=minf(g.y,p[j].distance_to(rat.grip("R")))
				hand_count.y+=1
			elif role==3:
				foot_floor=minf(foot_floor,p[j].y)
		hand_gap=Vector2(maxf(g.x,hand_gap.x),maxf(g.y,hand_gap.y))
		for e in datum.edge:
			var l:=p[e[0]].distance_to(p[e[1]])
			var base:=baseline[e[0]].distance_to(baseline[e[1]])
			if l-base>.018:
				stretch=maxf(stretch,l/maxf(base,.003))
				if l/maxf(base,.003)>1.8:large+=1
		for e in datum2.edge:
			var l:=q[e[0]].distance_to(q[e[1]])
			var base:=baseline2[e[0]].distance_to(baseline2[e[1]])
			if l-base>.018:
				signal_stretch=maxf(signal_stretch,l/maxf(base,.003))
				if l/maxf(base,.003)>1.8:signal_large+=1
	print("WEIGHTED hand closest worst ",hand_gap," count ",hand_count," feet deepest ",foot_floor," rope strain ",stretch," events ",large," wave strain ",signal_stretch," events ",signal_large)
	ck(hand_count.x>100 and hand_count.y>100,"both hand roles present in actual weighted source")
	ck(hand_gap.x<.016 and hand_gap.y<.016,"rope is within its radius of actual weighted hand sample")
	ck(foot_floor>-.018,"true weighted foot/toe floor preserved within 18mm")
	ck(large==0 and signal_large==0,"no sampled minor edge grows >1.8x with >18mm actual deformation")
	w.queue_free()
	await process_frame
	print("DOCK CREW WEIGHTED SUMMARY ",passes,"/",passes+failures)
	quit(1 if failures else 0)
