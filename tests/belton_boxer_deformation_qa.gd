extends SceneTree
## Measures likely weak points, not a pass/fail score. Test motions are
## isolated +25 degree bends, not production animation or collision edits.
const KNEES := {
	"stiffles":["FL_lower","FR_lower","BL_lower","BR_lower"],
	"larry":["FL_lower","FR_lower","BL_lower","BR_lower"],
	"carl":["frontcarpus.L","frontcarpus.R","backhock.L","backhock.R"],
	"alf":["frontlower.L","frontlower.R","backlower.L","backlower.R"],
	"casey":["foreelbow.L","foreelbow.R","hindhock.L","hindhock.R","casey_withers","casey_upper_neck"],
}
var total_stretched := 0
const LIMBS := ["upperarm.L","upperarm.R","forearm.L","forearm.R","shin.L","shin.R"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for d: Dictionary in Characters.ALL:
		if d.model != "belton": continue
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(d,"p1_")
		pet.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(pet)
		var sk:=pet.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var source: Node3D = load("res://assets/models/folk/belton.glb").instantiate()
		var original: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
		var edited: MeshInstance3D = pet.model.find_children("*","MeshInstance3D",true,false)[0]
		var original_arrays := original.mesh.surface_get_arrays(0)
		var painted_arrays := edited.mesh.surface_get_arrays(0)
		if sk.get_bone_count() < 26 or original_arrays[Mesh.ARRAY_VERTEX] != painted_arrays[Mesh.ARRAY_VERTEX] or original_arrays[Mesh.ARRAY_INDEX] != painted_arrays[Mesh.ARRAY_INDEX]:
			printerr("BELTON BOXER SKIN FAIL: missing new baked controls or source topology changed")
			quit(1)
			return
		source.free()
		var bodies: Array=[]
		for part in pet.model.find_children("*","MeshInstance3D",true,false):
			if part.skin==null or str(part.name).begins_with("Glove"):
				continue
			for i in part.mesh.get_surface_count():
				var a: Array=part.mesh.surface_get_arrays(i)
				if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_INDEX]==null:
					continue
				bodies.append(prep(sk,part.skin,a))
		for name_: String in KNEES.get(d.model,LIMBS):
			var id:=sk.find_bone(name_)
			if id<0:continue
			sk.reset_bone_poses()
			var base:=sk.get_bone_global_rest(id).basis.orthonormalized()
			var axis:=Vector3.FORWARD if name_.begins_with("upperarm") else Vector3.RIGHT
			sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(base.inverse()*axis,deg_to_rad(25.)))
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
			if name_.contains("arm"):
				total_stretched += totals.x
				if totals.y != 0 or max_ratio > 1.65:
					printerr("BELTON BOXER SKIN FAIL: ",name_)
					quit(1)
					return
			print("BEND | ",d.name," | ",name_," | ",totals.x," stretched edges | ",totals.y,
				" opened coincident pairs | %.2fx peak @ " % max_ratio,max_center)
		pet.free()
	if total_stretched > 3:
		printerr("BELTON BOXER SKIN FAIL total stretched=",total_stretched)
		quit(1)
		return
	print("BELTON_BOXER_SKIN_PASS total stretched=",total_stretched)
	quit()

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
