extends SceneTree
## CPU readback from native imported skin; check local and world-axis extremes.
var failed := 0
var passed := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if ok:
		print("CHICK_TORSO_PASS ",message)
		passed += 1
	else:
		printerr("CHICK_TORSO_FAIL ",message)
		failed += 1
func skin_vertices(sk: Skeleton3D, mi: MeshInstance3D, verts: PackedVector3Array, joints: PackedInt32Array, weights: PackedFloat32Array) -> PackedVector3Array:
	sk.force_update_all_bone_transforms()
	var maps: Array[Transform3D] = []
	for bind in mi.skin.get_bind_count():
		var id := sk.find_bone(mi.skin.get_bind_name(bind))
		if id < 0: id = mi.skin.get_bind_bone(bind)
		maps.append(sk.get_bone_global_pose(id) * mi.skin.get_bind_pose(bind))
	var out := PackedVector3Array()
	out.resize(verts.size())
	for i in verts.size():
		var pos := Vector3.ZERO
		for j in 4:
			pos += maps[joints[i*4+j]] * verts[i] * weights[i*4+j]
		out[i] = pos
	return out
func run() -> void:
	var rig_scene := (load("res://assets/models/folk/chick.glb") as PackedScene).instantiate()
	root.add_child(rig_scene)
	var sk: Skeleton3D = rig_scene.find_children("*","Skeleton3D",true,false)[0]
	var mi: MeshInstance3D = rig_scene.find_children("*","MeshInstance3D",true,false)[0]
	var ap: AnimationPlayer = rig_scene.find_children("*","AnimationPlayer",true,false)[0]
	ap.stop()
	check(sk.get_bone_count()==21 and mi.skin.get_bind_count()==21,"21 real native controls and binds retained")
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	sk.reset_bone_poses()
	var rest := skin_vertices(sk,mi,verts,joints,weights)
	var err := 0.0
	var weight_err := 0.0
	for i in verts.size():
		err=maxf(err,rest[i].distance_to(verts[i]))
		var total := 0.0
		for j in 4: total+=weights[i*4+j]
		weight_err=maxf(weight_err,absf(1.0-total))
	check(err<0.0001 and weight_err<0.001,"rest bind %.7f m, weight error %.7f" % [err,weight_err])
	var edges: Array[Vector2i]=[]
	var seen: Dictionary={}
	for i in range(0,tris.size(),3):
		for pair in [Vector2i(tris[i],tris[i+1]),Vector2i(tris[i+1],tris[i+2]),Vector2i(tris[i+2],tris[i])]:
			var e := Vector2i(mini(pair.x,pair.y),maxi(pair.x,pair.y))
			if not seen.has(e) and verts[e.x].distance_to(verts[e.y])>.002:
				edges.append(e)
				seen[e]=true
	var bones := ["spine","chest","head","thigh.L","thigh.R","tail","upperarm.L","forearm.L"]
	for bone in bones:
		var b := sk.find_bone(bone)
		check(b>=0,"native joint "+bone)
		var peak := 1.0
		var high := 0
		var global_basis := sk.get_bone_global_rest(b).basis.orthonormalized()
		var rest_q := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK,global_basis.inverse()*Vector3.RIGHT,global_basis.inverse()*Vector3.UP,global_basis.inverse()*Vector3.BACK]:
			for angle in [-25.0,25.0]:
				sk.reset_bone_poses()
				sk.set_bone_pose_rotation(b,rest_q*Quaternion(axis.normalized(),deg_to_rad(angle)))
				var posed := skin_vertices(sk,mi,verts,joints,weights)
				for e in edges:
					var ratio := posed[e.x].distance_to(posed[e.y])/verts[e.x].distance_to(verts[e.y])
					peak=maxf(peak,ratio)
					if ratio>1.60: high+=1
		check(peak<1.60 and high==0,"%s world/local +/-25 degree peak %.5f, %d high edges" % [bone,peak,high])
	sk.reset_bone_poses()
	for clip in ["idle","walk","run","act"]:
		check(ap.has_animation(clip),"original authored "+clip+" available")
	print("CHICK_TORSO_FINISH ",passed," failures=",failed)
	quit(1 if failed else 0)
