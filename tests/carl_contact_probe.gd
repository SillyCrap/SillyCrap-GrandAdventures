extends SceneTree

func _initialize() -> void:
	call_deferred(&"run")

func run() -> void:
	var n: Node3D=(load("res://assets/models/folk/carl.glb") as PackedScene).instantiate()
	root.add_child(n)
	var sk := n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var anim := n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	load("res://scripts/character_walk.gd").apply(anim,"carl")
	var helper = load("res://scripts/visual/carl_jump.gd").new()
	helper.setup(n,sk)
	sk.add_child(helper)
	var mesh := n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var m := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=m[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array=m[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array=m[Mesh.ARRAY_WEIGHTS]
	var width: int=ids.size()/vertices.size()
	var regions: Array= []
	var ok := true
	var neutral := PackedFloat32Array()
	for k in range(4):
		var limb: PackedInt32Array=helper._limbs[k]
		var which := sk.get_bone_name(limb[3])
		var samples := PackedInt32Array()
		var foot_vertices:=PackedInt32Array()
		var min_y:=INF
		var center:=Vector3.ZERO
		var weights_by_bone: Dictionary={}
		for i in vertices.size():
			var v:=vertices[i]
			if (v.x<-.035 if k%2==0 else v.x>.035) and (v.z>.025 if k<2 else v.z<-.12):
				min_y=minf(v.y,min_y)
				foot_vertices.append(i)
		for i in foot_vertices:
			if vertices[i].y>min_y+.022:continue
			samples.append(i)
			center+=vertices[i]
			for j in width:
				var w:=weights[i*width+j]
				if w>.001:
					var bin:=mesh.skin.get_bind_name(ids[i*width+j])
					weights_by_bone[bin]=weights_by_bone.get(bin,0.)+w
		regions.append(samples)
		center/=maxi(1,samples.size())
		for bin in weights_by_bone:
			weights_by_bone[bin]/=samples.size()
		neutral.append(center.y)
		ok = ok and samples.size()>=25 and float(weights_by_bone.get(which,0.0))>.98
		print(which," neutral core sole ",samples.size()," center ",center," min y=",min_y," weighted ",weights_by_bone)
	helper.install_gaits(anim)
	for gait in ["walk","run"]:
		anim.play(gait)
		anim.advance(0.0)
		var extrema: Array[Vector2]=[Vector2(INF,-INF),Vector2(INF,-INF),Vector2(INF,-INF),Vector2(INF,-INF)]
		var poses: Array=[]
		for k in 64:
			anim.seek(anim.current_animation_length*float(k)/64.0,true)
			var ranges: Array[Transform3D]=[]
			for bind in mesh.skin.get_bind_count():
				ranges.append(sk.get_bone_global_pose(sk.find_bone(mesh.skin.get_bind_name(bind)))*mesh.skin.get_bind_pose(bind))
			var p := PackedFloat32Array()
			for side in 4:
				var center:=Vector3.ZERO
				for idx: int in regions[side]:
					var pos:=Vector3.ZERO
					for j in width:
						pos+=(ranges[ids[idx*width+j]]*vertices[idx])*weights[idx*width+j]
					center+=pos
				center/=maxi(1,regions[side].size())
				extrema[side]=Vector2(minf(extrema[side].x,center.y),maxf(extrema[side].y,center.y))
				p.append(center.y)
				var onset := float(side%2)*.5 + (.25 if side<2 else 0.0)
				var duty: float = helper.WALK.y
				if gait=="run":
					onset = float(side%2)*.5 + (.5 if side>=2 else .0)
					duty=helper.TROT.y
				var phase:=fposmod(float(k)/64.-onset,1.0)
				if phase>.06 and phase<duty-.06:
					ok=ok and absf(center.y-neutral[side])<.009
			poses.append(p)
		for i in 4:
			ok=ok and extrema[i].y-neutral[i]>(.095 if gait=="run" else .055)
		print("CARL ",gait," extrema ",extrema)
		for index in range(0,64,8):
			print("CARL POSE ",index," ",poses[index])
	print("CARL CONTACT PASS" if ok else "CARL CONTACT FAIL")
	quit(0 if ok else 1)
