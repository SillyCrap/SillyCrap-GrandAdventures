extends SceneTree

func _initialize() -> void:
	call_deferred(&"run")

func check(ok:bool, note:String) -> bool:
	if not ok:
		printerr("QUEEN WING QA FAIL: ",note)
		quit(1)
	return ok

func run() -> void:
	if not check(ResourceLoader.exists("res://assets/models/folk/queen_base.glb"),"import the original queen mesh under queen_base.glb first"):return
	var old:Node3D=(load("res://assets/models/folk/queen_base.glb") as PackedScene).instantiate()
	var now:Node3D=(load("res://assets/models/folk/queenbee.glb") as PackedScene).instantiate()
	root.add_child(old)
	root.add_child(now)
	var one:=old.find_children("*","MeshInstance3D",true,false)
	var two:=now.find_children("*","MeshInstance3D",true,false)
	var sks:=now.find_children("*","Skeleton3D",true,false)
	var anims:=now.find_children("*","AnimationPlayer",true,false)
	if not check(one.size()==1 and two.size()==1 and sks.size()==1 and anims.size()==1,
		"original remains a single mesh instance and now has an actual skeleton/clip"):return
	var src:=one[0] as MeshInstance3D
	var rig:=two[0] as MeshInstance3D
	var sk:=sks[0] as Skeleton3D
	var ap:=anims[0] as AnimationPlayer
	var a:=src.mesh.surface_get_arrays(0)
	var b:=rig.mesh.surface_get_arrays(0)
	if not check(a[Mesh.ARRAY_INDEX].size()==111630 and b[Mesh.ARRAY_INDEX].size()==111630,
		"geometry count changed"):return
	if not check(_triangles(a)==_triangles(b),
		"original painted triangle appearance changed; vertex array sizes "+str([a[0].size(),b[0].size()])):return
	if not check(sk.get_bone_count()==5 and ap.has_animation("idle") and rig.skin!=null,"four hinge bones and real idle animation"):return
	var names:=["WingOuter.L","WingInner.L","WingInner.R","WingOuter.R"]
	for n in names:
		if not check(sk.find_bone(n)>=0,"missing hinge "+n):return
	var points:PackedVector3Array=b[Mesh.ARRAY_VERTEX]
	var j:PackedInt32Array=b[Mesh.ARRAY_BONES]
	var w:PackedFloat32Array=b[Mesh.ARRAY_WEIGHTS]
	var group:Array[Array]=[[],[],[],[]]
	var still:Array[int]=[]
	for i in points.size():
		if points[i].z > -.104:
			still.append(i)
		for k in 4:
			if w[i*4+k]>.98:
				var index:=names.find(rig.skin.get_bind_name(j[i*4+k]))
				if index>=0:group[index].append(i)
	sk.reset_bone_poses()
	sk.force_update_all_bone_transforms()
	var bind:=_surface(sk,rig.skin,points,j,w)
	var neutral_delta:=0.0
	for i in points.size():
		neutral_delta=maxf(neutral_delta,bind[i].distance_to(points[i]))
	if not check(neutral_delta<.0002,"rest silhouette moved "+str(neutral_delta)):return
	var reps:Array[Vector3]=[]
	var max_wing_moves: Array[float]=[0.,0.,0.,0.]
	var max_body_move:=0.
	var clip:=ap.get_animation("idle")
	clip.loop_mode=Animation.LOOP_LINEAR
	ap.play("idle")
	for time in [.0,.037,.079,.120,.155]:
		ap.seek(time,true)
		sk.force_update_all_bone_transforms()
		var displaced:=_surface(sk,rig.skin,points,j,w)
		for i in still:
			max_body_move=maxf(max_body_move,displaced[i].distance_to(bind[i]))
		for leg in 4:
			for i in group[leg]:
				max_wing_moves[leg]=maxf(max_wing_moves[leg],displaced[i].distance_to(bind[i]))
	if not check(max_body_move<.00005,"cap, staff, face, dress or body moved "+str(max_body_move)):return
	for i in 4:
		if not check(group[i].size()>200 and max_wing_moves[i]>.033,"wing branch didn't move "+str([i,group[i].size(),max_wing_moves[i]])):return
	print("QUEEN WING QA PASS: four real wings each move ",max_wing_moves," m; body (",still.size(),
		" samples) unchanged; original single mesh, 37210 triangles and identical UVs. No copied geometry.")
	quit(0)

func _surface(s:Skeleton3D,skin_:Skin,points:PackedVector3Array,j:PackedInt32Array,w:PackedFloat32Array)->PackedVector3Array:
	var transforms:Array[Transform3D]=[]
	for k in skin_.get_bind_count():
		var bone:=s.find_bone(skin_.get_bind_name(k))
		if bone<0:bone=skin_.get_bind_bone(k)
		transforms.append(s.get_bone_global_pose(bone)*skin_.get_bind_pose(k))
	var result:=PackedVector3Array()
	result.resize(points.size())
	for i in points.size():
		var v:=Vector3.ZERO
		for k in 4:
			if w[i*4+k] <= .000001:continue
			v+=transforms[j[i*4+k]]*points[i]*w[i*4+k]
		result[i]=v
	return result

func _triangles(a:Array)->Dictionary:
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var n:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var fingerprints:Dictionary={}
	for i in range(0,n.size(),3):
		var corners: PackedStringArray=[]
		for k in 3:
			var j:int=n[i+k]
			corners.append("%s/%s" % [v[j].snapped(Vector3.ONE*.00005), uv[j].snapped(Vector2.ONE*.00005)])
		corners.sort()
		var key: String = "|".join(corners)
		fingerprints[key]=int(fingerprints.get(key,0))+1
	return fingerprints
