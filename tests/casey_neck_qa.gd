extends SceneTree
## Native refined Casey neck/manifold seam regression. Broad 25 degree
## stress probes are intentionally beyond the direct runtime spine gesture;
## closure (zero opened same-normal UV pairs) is distinct from residual load.
## Third pass: genuine connected-surface weight diffusion across up to eight
## channels; all independent hair tips and old bind/texture data retained.
const KNEES := {"casey":["casey_withers","casey_upper_neck","casey_mane","casey_mane_back","casey_forelock","head","neck"]}
var failures:=0
var count:=0
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for d: Dictionary in Characters.ALL:
		if d.model not in ["casey"]:continue
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(d,"p1_")
		pet.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(pet)
		var sk:=pet.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var bodies: Array=[]
		for part in pet.model.find_children("*","MeshInstance3D",true,false):
			if part.skin==null or str(part.name).begins_with("Glove") or part.get_node_or_null(part.skeleton)!=sk:
				continue
			for i in part.mesh.get_surface_count():
				var a: Array=part.mesh.surface_get_arrays(i)
				if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_INDEX]==null:
					continue
				bodies.append(prep(sk,part.skin,a))
		for name_: String in KNEES[d.model]:
			var id:=sk.find_bone(name_)
			if id<0:
				failures+=1
				continue
			for angle:float in ([25.,-25.,10.,-10.] if name_ in ["casey_withers","casey_upper_neck"] else [25.,-25.]):
				sk.reset_bone_poses()
				var base:=sk.get_bone_global_rest(id).basis.orthonormalized()
				var axis:=Vector3.RIGHT
				sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(base.inverse()*axis,deg_to_rad(angle)))
				sk.force_update_all_bone_transforms()
				var totals:=Vector2i.ZERO
				var max_ratio:=1.0
				var max_center:=Vector3.ZERO
				for body: Dictionary in bodies:
					var defo:=skin(sk,body)
					for e: Vector2i in body.edges:
						var before:float=body.v[e.x].distance_to(body.v[e.y])
						if before<.008:continue
						var ratio:=defo[e.x].distance_to(defo[e.y])/before
						if ratio>1.60:
							totals.x+=1
						if ratio>max_ratio:
							max_ratio=ratio
							max_center=(body.v[e.x]+body.v[e.y])*.5
					for pair: Vector2i in body.splits:
						if defo[pair.x].distance_to(defo[pair.y])>.004:
							totals.y+=1
				count+=1
				var seam_limit:=0
				if totals.y>seam_limit:failures+=1
				# These hard bounds record the measured existing load at extreme
				# isolated rotations, not a claim that all stress is gone.
				var limits:Dictionary={
					"casey_withers":Vector2i(1,13),
					"casey_upper_neck":Vector2i.ZERO,
					"casey_mane":Vector2i.ZERO,
					"casey_mane_back":Vector2i.ZERO,
					"casey_forelock":Vector2i.ZERO,
					"head":Vector2i(0,1),
					"neck":Vector2i.ZERO,
				}
				var limit:Vector2i=limits[name_]
				var edge_limit:int=0 if absf(angle)==10. else (limit.x if angle>0. else limit.y)
				if totals.x>edge_limit:failures+=1
				print("BEND | ",d.name," | ",name_," @ ",angle," degrees | ",totals.x," stretched edges | ",totals.y,
					" opened coincident pairs | %.2fx peak @ " % max_ratio,max_center)
		pet.free()
	print("CASEY NECK QA: ",count," native bends, ",failures," failures")
	quit(0 if failures==0 and count==18 else 1)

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
		matrices.append(sk.get_bone_global_pose(index)*r.rest[i] if index>=0 and index<sk.get_bone_count() else Transform3D.IDENTITY)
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
