extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func _check(ok: bool, msg: String) -> bool:
	if not ok:
		printerr("CHEEKS FEATHER NATIVE FAIL: ",msg)
		quit(1)
	return ok

func run() -> void:
	# Place the exact b72730e foot-only GLB in an imported repro fixture
	# at res://assets/models/folk/baseline.glb before running this A/B probe.
	if not _check(ResourceLoader.exists("res://assets/models/folk/baseline.glb"),"import the documented b72730e reference GLB first"):return
	var m:Array[Dictionary]=[]
	var skeleton:Array[Skeleton3D]=[]
	var anims:Array[AnimationPlayer]=[]
	var geo:Array[Array]=[]
	for name_ in ["baseline","cheeks"]:
		var p:Node3D=(load("res://assets/models/folk/%s.glb"%name_) as PackedScene).instantiate()
		root.add_child(p)
		var sk:=p.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var part:=p.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var a:=part.mesh.surface_get_arrays(0)
		skeleton.append(sk)
		anims.append(p.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer)
		geo.append(a)
		m.append(prep(sk,part.skin,a))
	for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV]:
		if not _check(geo[0][k]==geo[1][k],"source geometry must not change"):return
	for i in skeleton[0].get_bone_count():
		if not _check(skeleton[0].get_bone_name(i)==skeleton[1].get_bone_name(i)
			and skeleton[0].get_bone_rest(i).is_equal_approx(skeleton[1].get_bone_rest(i)),
			"rest skeleton changed"): return
	var expected: Dictionary = {
		"upperarm.L":Vector2i(7,3),
		"forearm.L":Vector2i(5,0),
		"shin.L":Vector2i(9,0),
	}
	var results:Dictionary={}
	for n: String in expected:
		var counts := Vector2i.ZERO
		var means := Vector2.ZERO
		var horn_means := Vector2.ZERO
		for i in [0,1]:
			var body=m[i]
			var sk:=skeleton[i]
			var id:=sk.find_bone(n)
			sk.reset_bone_poses()
			sk.force_update_all_bone_transforms()
			var neutral:=skin(sk,body)
			var area:=sk.get_bone_global_rest(id).basis.orthonormalized()
			var axis:=Vector3.FORWARD if n.begins_with("upperarm") else Vector3.RIGHT
			sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()
				*Quaternion(area.inverse()*axis,deg_to_rad(25.)))
			sk.force_update_all_bone_transforms()
			var changed:=skin(sk,body)
			for e:Vector2i in body.edges:
				var l:float=neutral[e.x].distance_to(neutral[e.y])
				if l>=.008 and changed[e.x].distance_to(changed[e.y])>1.60*l:
					counts[i]+=1
			var ct:=Vector2i.ZERO
			for x in neutral.size():
				var p:Vector3=body.v[x]
				if p.y>.72 and absf(p.x)<.16 and p.z<.26:
					means[i]+=neutral[x].distance_to(changed[x])
					ct.x+=1
				if p.x<-.34 and p.z>.31:
					horn_means[i]+=neutral[x].distance_to(changed[x])
					ct.y+=1
			means[i]/=ct.x
			horn_means[i]/=ct.y
		if not _check(counts==expected[n],n+" unexpected hot edges "+str(counts)):return
		if n=="upperarm.L" and not _check(means.y < means.x*.12,"left arm still pulls face"):return
		if n=="forearm.L" and not _check(absf(horn_means.y-horn_means.x)<.000001,"megaphone motion changed"):return
		results[n]=counts
	print("CHEEKS FEATHER NATIVE PASS: ",results,
		" 25-degree old/new drags; same skeleton, geometry, normals, UVs, original megaphone follows its joint.")
	quit(0)

func prep(sk: Skeleton3D, binding: Skin, a: Array) -> Dictionary:
	var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var bones:=PackedInt32Array()
	var rest: Array[Transform3D]=[]
	for bind in binding.get_bind_count():
		var b:=sk.find_bone(binding.get_bind_name(bind))
		bones.append(b if b>=0 else binding.get_bind_bone(bind))
		rest.append(binding.get_bind_pose(bind))
	var edges: Dictionary={}
	for t in range(0,idx.size()-2,3):
		for i in 3:
			var x:=idx[t+i]
			var y:=idx[t+(i+1)%3]
			edges[Vector2i(mini(x,y),maxi(x,y))]=true
	var clusters: Dictionary={}
	for i in v.size():
		var at:=Vector3i(roundi(v[i].x*100000.),roundi(v[i].y*100000.),roundi(v[i].z*100000.))
		if not clusters.has(at):clusters[at]=PackedInt32Array()
		clusters[at].append(i)
	var splits: Array[Vector2i]=[]
	for group: PackedInt32Array in clusters.values():
		if group.size()<2 or group.size()>12:continue
		for i in group.size()-1:
			for j in range(i+1,group.size()):
				if n[group[i]].dot(n[group[j]])>.89:
					splits.append(Vector2i(group[i],group[j]))
	return {"v":v,"j":a[Mesh.ARRAY_BONES],"w":a[Mesh.ARRAY_WEIGHTS],"rest":rest,"bones":bones,"edges":edges.keys(),"splits":splits}

func skin(sk: Skeleton3D, r: Dictionary) -> PackedVector3Array:
	var v: PackedVector3Array=r.v
	var j: PackedInt32Array=r.j
	var w: PackedFloat32Array=r.w
	var matrices: Array[Transform3D]=[]
	for i in r.bones.size():
		var index: int=r.bones[i]
		matrices.append(sk.get_bone_global_pose(index)*r.rest[i] if index>=0 else Transform3D.IDENTITY)
	@warning_ignore("integer_division")
	var width:=j.size()/v.size()
	var out:=PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		var on:=Vector3.ZERO
		var total:=0.0
		for offset in width:
			var p:=i*width+offset
			var influence:=w[p]
			if influence>.0001 and j[p]<matrices.size():
				on+=(matrices[j[p]]*v[i])*influence
				total+=influence
		out[i]=on/total if total>.0 else v[i]
	return out
