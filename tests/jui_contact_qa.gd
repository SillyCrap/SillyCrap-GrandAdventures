extends "res://tests/spicy_jui_qa.gd"
## godot --headless --fixed-fps 60 -s tests/jui_contact_qa.gd
## Skin the bottom 15 mm of each foot on the CPU. An unweighted end
## marker can look correct even as a visible hoof passes through the floor.
var sk: Skeleton3D
var legs: Array[Vector3i]
var soles := []
var plant := []
var swing := []
var marked := false
var feet := 0

func setup_feet():
	sk=p.face_pose.get_skeleton()
	legs=Acting.legs_for(sk)
	var mi: MeshInstance3D=sk.get_node("Runtime") if p.who=="super_slug" else sk.find_child("Meshy_AI_*",false,false)
	var bone_ids: Array[int]=[]
	var membership: Array[int]=[]
	for j in mi.skin.get_bind_count():
		var name_ := mi.skin.get_bind_name(j)
		var b := sk.find_bone(name_) if name_!=&"" else mi.skin.get_bind_bone(j)
		bone_ids.append(b)
		var part := -1
		while b>=0:
			for i in legs.size():
				if legs[i].x==b:part=i
			b=sk.get_bone_parent(b)
		membership.append(part)
	soles.clear()
	plant.clear()
	swing.clear()
	var low: Array[float]=[]
	for i in legs.size():
		low.append(INF)
		soles.append([])
		plant.append([])
		swing.append([])
	# Casey has a separate surface and a different number of weights on
	# the repaired foot. Search the whole skin before filtering vertices.
	var buffers := []
	for idx in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(idx)
		var verts: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride := bones.size()/verts.size()
		var tags := PackedInt32Array()
		for i in verts.size():
			var best := i*stride
			for k in range(best+1,best+stride):
				if weights[k]>weights[best]:best=k
			var part := membership[bones[best]]
			tags.append(part)
			if part>=0:low[part]=minf(low[part],verts[i].y)
		buffers.append([verts,bones,weights,stride,tags])
	for row in buffers:
		for i in row[0].size():
			var part: int=row[4][i]
			var v: Vector3=row[0][i]
			if part<0 or v.y>low[part]+.015:continue
			var links := []
			for j in range(i*row[3],(i+1)*row[3]):
				var index: int=row[1][j]
				if row[2][j]>.0001:
					links.append([bone_ids[index],mi.skin.get_bind_pose(index)*v,row[2][j]])
			soles[part].append(links)

func mark_pose():
	marked=true

func sample_soles():
	# A second skeleton update may restore the unmodified pose.
	if not marked:return
	marked=false
	var f=p.face_pose
	if f.action!="spicy" or f.heat_clock<.85 or f.heat_clock>1.80:return
	var poses: Array[Transform3D]=[]
	for id in sk.get_bone_count():
		poses.append(sk.global_transform*sk.get_bone_global_pose(id))
	for i in legs.size():
		var phase: float=f.foot_beat*(1. if i%2==0 else -1.)
		if absf(phase)<.68:continue
		var floor_y := INF
		for point in soles[i]:
			var y := 0.
			for link in point:y+=(poses[link[0]]*link[1]).y*link[2]
			floor_y=minf(floor_y,y)
		if phase>0.:
			swing[i].append(floor_y)
		else:
			var ankle := poses[legs[i].z].origin
			plant[i].append(Vector3(ankle.x,floor_y,ankle.z))

func contacts():
	var worst := Vector3.ZERO
	for i in legs.size():
		var label := " leg %d" % i
		var valid: bool=soles[i].size()>0 and plant[i].size()>=6 and swing[i].size()>=6
		verify(valid,"sole samples"+label)
		if not valid:continue
		var bound: AABB=AABB(plant[i][0],Vector3.ZERO)
		for at in plant[i]:bound=bound.expand(at)
		var err := maxf(absf(bound.position.y),absf(bound.end.y))
		var drift := maxf(bound.size.x,bound.size.z)
		var rise := float(swing[i].max())-bound.end.y
		verify(err<.008,"planted sole within 8 mm"+label)
		verify(drift<.003,"planted ankle drift below 3 mm"+label)
		verify(rise>.014,"visible lifted foot"+label)
		worst=worst.max(Vector3(err,drift,rise))
		feet+=1
	print("SOLE ",p.who," feet ",legs.size()," max mm (contact, drift, lift) ",(worst*1000.).snapped(Vector3.ONE*.01))

func hero():
	var f=p.face_pose
	var driver=sk.get_node_or_null("CastMaterials")
	verify(driver!=null and driver.cheeks and driver.body==f.cheeks and driver.coat!=null,"fitted hero surfaces")
	if not driver or not f.cheeks:return
	var body: MeshInstance3D=driver.body
	var coat: MeshInstance3D=driver.coat
	verify(body.skin==coat.skin and body.get_blend_shape_count()==2 and coat.get_blend_shape_count()==3,"shared bind and separate controls")
	var raw=load("res://assets/models/"+p.who+".glb").instantiate()
	var original: Mesh=raw.find_child(body.name,true,false).mesh
	# A fresh import with the project .import sidecars must match the
	# resource bake. A fixture missing both scales can pass a relative test.
	var expected := 1.05 if p.who=="stiffles" else 1.45
	verify(absf(p.body_h-expected)<.001,"shipped actor height")
	var bounds := original.get_aabb().grow(.06)
	verify(bounds.encloses(coat.mesh.get_aabb()),"guard hairs fitted at import scale")
	verify(bounds.has_point(Acting.PROFILES[p.who][0]),"bite stays on the scaled muzzle")
	verify(body.mesh.get_surface_count()==original.get_surface_count(),"all material slots")
	for i in original.get_surface_count():
		var a := original.surface_get_arrays(i)
		var b := body.mesh.surface_get_arrays(i)
		verify(a[Mesh.ARRAY_VERTEX]==b[Mesh.ARRAY_VERTEX] and a[Mesh.ARRAY_INDEX]==b[Mesh.ARRAY_INDEX] and a[Mesh.ARRAY_TEX_UV]==b[Mesh.ARRAY_TEX_UV],"neutral geometry and UVs %d"%i)
		verify(body.mesh.get("_surfaces")[i].get("lods",[]).size()==original.get("_surfaces")[i].get("lods",[]).size(),"LOD count %d"%i)
	raw.free()
	p.chew(true)
	var left := 0.
	var right := 0.
	for n in 90:
		await physics_frame
		var diff := body.get_blend_shape_value(0)-body.get_blend_shape_value(1)
		left=maxf(left,diff)
		right=maxf(right,-diff)
	verify(left>.32 and right>.32,"alternate cheek load")
	verify(is_zero_approx(body.get_blend_shape_value(0)) and is_zero_approx(body.get_blend_shape_value(1)),"release after gulp")

func run():
	setup_stage()
	for spec in Characters.STARTERS+[Characters.SLUG]:
		if not OS.get_cmdline_user_args().is_empty() and spec.model not in OS.get_cmdline_user_args():continue
		await spawn(spec)
		setup_feet()
		if p.who in ["stiffles","larry"]:await hero()
		verify(spicy.start(p,m),"start contact test")
		var f=p.face_pose
		marked=false
		f.snack.modification_processed.connect(mark_pose)
		sk.skeleton_updated.connect(sample_soles)
		await frames(112)
		sk.skeleton_updated.disconnect(sample_soles)
		f.snack.modification_processed.disconnect(mark_pose)
		contacts()
		verify(f.snack.eyes.size()==2 and f.snack.flush.albedo_color.a>.8,"both eyes flush")
		for eye: MeshInstance3D in f.snack.eyes:
			var original: MeshInstance3D=sk.get_node(NodePath(eye.mesh.get_meta("body_name")))
			verify(eye.get_node(eye.skeleton)==sk and eye.skin==original.skin and eye.transform==original.transform,"eye skin follows source")
			var eye_arrays:=eye.mesh.surface_get_arrays(0)
			verify(eye_arrays[Mesh.ARRAY_BONES].size()==eye_arrays[Mesh.ARRAY_WEIGHTS].size() and eye_arrays[Mesh.ARRAY_COLOR].size()>0,"skinned blush data")
		if f.cheeks:
			verify(minf(f.cheeks.get_blend_shape_value(0),f.cheeks.get_blend_shape_value(1))>.55,"full cheeks while aiming")
			verify(f.materials.coat.get_blend_shape_value(0)>.4,"bristled fur")
		p.get_node("SpicyJui").cancel()
		await frames(8)
		verify(f.action=="" and not f.snack.active and not f.snack.visible and f.foot_beat==0.,"cancel restores rig")
		if f.materials:verify(f.materials.heat==0.,"cancel releases coat")
		if f.cheeks:verify(f.cheeks.get_blend_shape_value(0)==0. and f.cheeks.get_blend_shape_value(1)==0.,"cancel clears pressure")
		p.queue_free()
		await frames(2)
	if OS.get_cmdline_user_args().is_empty():verify(feet==36,"full cast")
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("JUI CONTACT QA ",checks-failures,"/",checks," feet ",feet)
	quit(1 if failures or feet==0 else 0)
