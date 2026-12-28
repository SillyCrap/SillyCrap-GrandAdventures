extends "res://tests/cast_performance_qa.gd"
## godot --headless --fixed-fps 60 -s tests/traveller_motion_qa.gd
## Ordinary NPCs and player seats, using their actual imported skins and clips.

func seat(key:String):
	var a=load("res://scripts/pet.gd").new()
	a.setup(Characters.named(key.capitalize()),"p1_")
	return mount(a)


func surface(a,key:String) -> void:
	var sk := rig(a)
	var mat = sk.get_node("CastMaterials")
	var dog := key=="gomez"
	var mesh:ArrayMesh=mat.body.mesh
	var hair:ArrayMesh=mat.coat.mesh
	var skin:Skin=mat.body.skin
	var count: int = {"gomez":27,"belton":26,"ram":25}[key]
	check(sk.get_bone_count()==count and skin.get_bind_count()==count,key+" all joints retained")
	check(mat.body.get_active_material(0)!=null,key+" original artwork")
	check(mat.body.skin==mat.coat.skin and mat.coat.get_node(mat.coat.skeleton)==sk,key+" shared skeleton")
	var source=load("res://assets/models/folk/"+key+".glb").instantiate()
	var bounds: Array=[null]
	a._aabb(source,Transform3D.IDENTITY,bounds,true)
	var original:AABB=bounds[0]
	var center:=original.get_center()
	var scale:float=a.model.scale.x
	check(is_equal_approx(a.body_h,original.size.y*scale),key+" original collider height")
	check(a.model.position.is_equal_approx(-Vector3(center.x,original.position.y,center.z)*scale),key+" original center")
	source.free()
	check(mesh.get_blend_shape_count()==(2 if key=="ram" else 3) and hair.get_blend_shape_count()==3,key+" material, expression and fur modes")
	check(mesh.surface_get_array_index_len(0)<3*int({"gomez":8479,"belton":7795,"ram":7380}[key]),key+" lighter base topology")
	check(hair.surface_get_array_index_len(0)==9*int({"gomez":385,"belton":235,"ram":275}[key]),key+" tuft count")
	check(hair._surfaces[0].get("lods",[]).size()==4,key+" two reduced hair levels")
	check(mat.coat.visibility_range_end==(13. if mat.FINE.lite else 25.),key+" platform cutoff")
	var data:=mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var stride:=int(joints.size()/verts.size())
	check(stride==(8 if dog else 4),key+" skin layout")
	var ids := {}
	var welded := PackedInt32Array()
	var seam := true
	var valid := true
	var moving := 0
	for i in verts.size():
		var v:=verts[i]
		if not ids.has(v):ids[v]=i
		var j:int=ids[v]
		welded.append(j)
		var total:=0.
		for k in stride:
			var idx:=i*stride+k
			var bind:=joints[idx]
			var w:=weights[idx]
			total+=w
			valid=valid and bind<count and bind>=0 and w>=0.
			seam=seam and joints[j*stride+k]==bind and is_equal_approx(weights[j*stride+k],w)
			if key=="belton" and skin.get_bind_name(bind)==&"jiggle" and w>0.:
				valid=valid and v.y>.13 and v.y<=.211 and absf(v.x+.067)<.042 and absf(v.z+.139)<.044
				if w>.9:moving+=1
		valid=valid and absf(total-1.)<.00024
	check(valid,key+" valid normalized weights and localized details")
	check(seam,key+" coincident UV splits stay together")
	if key=="belton":check(moving>=14,"pendulum has a weighted core")
	var directed := {}
	var closed:=true
	for i in range(0,faces.size(),3):
		var p:=verts[faces[i]]
		var q:=verts[faces[i+1]]
		var r:=verts[faces[i+2]]
		closed=closed and (q-p).cross(r-p).length_squared()>1.e-16
		for j in 3:
			var edge:=Vector2i(welded[faces[i+j]],welded[faces[i+(j+1)%3]])
			closed=closed and not directed.has(edge)
			directed[edge]=true
	for edge:Vector2i in directed:
		closed=closed and directed.has(Vector2i(edge.y,edge.x))
	check(closed,key+" nondegenerate closed shell with consistent winding")
	for mode in mesh.surface_get_blend_shape_arrays(0):
		var displaced:=0
		for delta:Vector3 in mode[Mesh.ARRAY_VERTEX]:
			if delta.length()>.001:displaced+=1
		check(displaced>12 and displaced<verts.size()/3,key+" localized expression/material mode")
	for mode in hair.surface_get_blend_shape_arrays(0):
		var d:PackedVector3Array=mode[Mesh.ARRAY_VERTEX]
		var anchored:=true
		for i in range(0,d.size(),5):
			anchored=anchored and d[i].is_zero_approx() and d[i+1].is_zero_approx() and d[i+4].length()>.001
		check(anchored,key+" fixed roots and active tips")
	print(key," triangles ",faces.size()/3," welded ",ids.size()," imported ",verts.size()," influences ",stride," hair ",hair.surface_get_array_len(0))


func pair(a,b,key:String) -> void:
	var m=rig(a).get_node("CastMaterials")
	var other=rig(b).get_node("CastMaterials")
	check(m.body.mesh==other.body.mesh and m.coat.mesh==other.coat.mesh,key+" shares resources")
	check(m.body!=other.body and m.coat!=other.coat,key+" independent player and NPC")
	var still=m.body.get_blend_shape_value(1)
	other.step(1./60.,Vector3(1.,0.,-5.),Vector3(3.,6.,2.),-2.,1.)
	check(other._cloth.y>.10 and other._fur.x>.1,key+" impulse moves fur and fabric or steam")
	check(m.body.get_blend_shape_value(1)==still,key+" no motion bleed")
	for i in 120:other.step(1./60.,Vector3.ZERO,Vector3.ZERO,0.,0.)
	check(other._cloth.length()<.001 and other._fur.length()<.001,key+" materials settle")
	var far=load("res://scripts/far_animation_rest.gd").new()
	var ctl=rig(a).get_node("GrannyMotion" if key=="ram" else "TravellerMotion")
	far.suspend(a,a.model)
	check(not ctl.active and not m.active,key+" no offscreen work when suspended")
	far.resume(a)
	check(ctl.active and m.active,key+" returns to view")
	surface(b,key)


func perform(a, clip:String, phase:float) -> void:
	var sk:=rig(a)
	var time:float=a.anim.get_animation(clip).length*phase
	sample(a,clip,time)
	var l:=bone(a,"foot.L")
	var r:=bone(a,"foot.R")
	var jaw:=sk.get_bone_pose(sk.find_bone("jaw"))
	var ctl=sk.get_node("TravellerMotion")
	ctl._process_modification_with_delta(1./60.)
	check(l.is_equal_approx(bone(a,"foot.L")) and r.is_equal_approx(bone(a,"foot.R")),clip+" preserves planted contacts")
	check(sk.get_bone_pose(sk.find_bone("jaw")).is_equal_approx(jaw),clip+" leaves speech articulation alone")


func wolf(a,p) -> void:
	var ctl=rig(a).get_node("TravellerMotion")
	a.state="sit"
	sample(a,"idle",.14,ctl,20)
	ctl.clock=.06
	perform(a,"idle",.15)
	var rub:=bone(a,"paw_digits.R").origin.distance_to(bone(a,"paw_digits.L").origin)
	ctl.clock=2.
	perform(a,"idle",.15)
	var open:=bone(a,"paw_digits.R").origin.distance_to(bone(a,"paw_digits.L").origin)
	check(ctl.warmth>.98 and open>rub+.06,"Gomez draws paws together then spreads them to warm")
	a.velocity=Vector3.RIGHT*1.5
	sample(a,"walk",.22,ctl,14)
	check(ctl.warmth==0.,"walking releases barrel pose")
	check(is_equal_approx(a.anim.get_animation("walk").length,p.anim.get_animation("walk").length),"NPC and player patient walk")
	perform(p,"idle",.23)
	check(rig(p).get_node("TravellerMotion").warmth==0.,"player away from fire")
	for move in ["walk","run","moves/sled_spin","moves/switchback_r","moves/switchback_l"]:
		perform(p,move,.33)
		var head:=bone(p,"head")
		sample(p,move,p.anim.get_animation(move).length*.33)
		check(not head.is_equal_approx(bone(p,"head")),move+" expressive head accent")
	p.fainted=true
	perform(p,"moves/sled_spin",.16)
	check(rig(p).get_node("CastMaterials").body.get_blend_shape_value(2)==0.,"faint releases brow")
	p.fainted=false
	print("Gomez paw separation ",rub," -> ",open)


func bull(a,p) -> void:
	var ctl=rig(p).get_node("TravellerMotion")
	for t in [.16,.25,.36,.5,.67,.87]:
		perform(p,"fidget",t)
		check(bone(p,"front_hoof.L").origin.z>.20 and bone(p,"front_hoof.R").origin.z>.20,"both cuffs forward in feint "+str(t))
	perform(p,"moves/rising_cross",.16)
	var coil:=bone(p,"front_hoof.R").origin
	perform(p,"moves/rising_cross",.4)
	var punch:=bone(p,"front_hoof.R").origin
	check(punch.z>coil.z+.24 and punch.y>coil.y+.12,"rising cross connects forward inside live window")
	check(ctl.body.get_blend_shape_value(2)>.8,"brow follows contact")
	perform(p,"moves/rising_cross",.95)
	check(bone(p,"front_hoof.R").origin.z<punch.z-.17,"cross recovers to guard")
	perform(a,"act",.16)
	check(bone(a,"front_hoof.R").origin.z>.48,"immediate rescue jab")
	for clip in ["moves/rope_slip_l","moves/rope_slip_r"]:perform(p,clip,.39)
	print("Belton cross ",coil," -> ",punch)


func pendulum(a,p) -> void:
	var sim=rig(p).get_node("BeltonSecondarySpring")
	var other=rig(a).get_node("BeltonSecondarySpring")
	var expected:=Vector3.ZERO
	for hz in [30,60,120]:
		sim._clear()
		var dt:=1./float(hz)
		for i in hz/10:sim.step(dt,Vector3.BACK*6. if i==0 else Vector3.ZERO,Vector3.DOWN,0.)
		check(sim.offset.z<-.024,"weight trails forward acceleration "+str(hz))
		if hz==30:expected=sim.offset
		check(expected.distance_to(sim.offset)<.003,"comparable travel "+str(hz))
		for i in hz/2:sim.step(dt,Vector3.ZERO,Vector3.DOWN,0.)
		sim.step(dt,Vector3.UP*7.,Vector3.DOWN,7.)
		check(sim.offset.y<-.001,"landing compresses "+str(hz))
		var rebound:=false
		for i in 3*hz:
			sim.step(dt,Vector3.ZERO,Vector3.DOWN,0.)
			rebound=rebound or sim.offset.y>.001
		check(rebound and sim.offset.length()<.0002,"rebound and settle "+str(hz))
	var limited:=true
	for i in 180:
		sim.step(.08,Vector3(9.,-12.,19.)*cos(.77*i),Vector3.DOWN,5.)
		limited=limited and sim.offset.is_finite() and (sim.swing/Vector2(sim.SIDE_LIMIT,sim.FORE_LIMIT)).length()<1.0001
	check(limited,"limited swing under low-rate impulses")
	sim._clear()
	sample(p,"idle",.14,sim)
	var start:=bone(p,"jiggle")
	var root:=bone(p,"hips")
	var tip:=Vector3(-.067,.146,-.139)
	p.velocity=rig(p).global_basis.orthonormalized()*Vector3.BACK*6.
	sample(p,"idle",.14,sim,7)
	var pivot:Vector3=sim.PIVOT
	var delta:=bone(p,"jiggle")*start.affine_inverse()
	check((delta*tip).distance_to(tip)>.023,"actual weighted core moves")
	check((delta*pivot).distance_to(pivot)<.002,"no lateral detachment")
	check(root.is_equal_approx(bone(p,"hips")) and other.offset.is_zero_approx(),"hips and other instance unaffected")
	p.position.z+=10.
	sample(p,"idle",.14,sim)
	check(sim.offset.is_zero_approx() and sim.tail_angle.is_zero_approx(),"teleport resets")
	print("Belton measured tip travel ",(delta*tip).distance_to(tip))


func run() -> void:
	root.add_child(stage)
	var g=npc("Gomez")
	var b=npc("Belton")
	var gp=seat("gomez")
	var bp=seat("belton")
	pair(g,gp,"gomez")
	pair(b,bp,"belton")
	wolf(g,gp)
	bull(b,bp)
	pendulum(b,bp)
	stage.queue_free()
	await process_frame
	print("TRAVELLER QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
