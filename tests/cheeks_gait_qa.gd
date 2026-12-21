extends SceneTree
const GAIT := preload("res://scripts/visual/cheeks_gait.gd")
const STOCK := preload("res://assets/models/folk/cheeks.glb")

func _initialize() -> void: run.call_deferred()

func check(ok: bool, why: String) -> bool:
	if not ok:
		printerr("CHEEKS GAIT FAIL: ",why)
		quit(1)
	return ok

func ticks(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	var bird := STOCK.instantiate()
	root.add_child(bird)
	var sk := bird.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var mesh := bird.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var a := bird.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var arrays := mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var soles := [PackedInt32Array(),PackedInt32Array()]
	for i in points.size():
		var p := points[i]
		if p.y<.032 and absf(p.x)>.048 and p.length()<.38:
			var which := 0 if p.x<0.0 else 1
			soles[which].append(i)
	if not check(soles[0].size()>10 and soles[1].size()>10,"need real independent sole geometry"): return
	var kept := {}
	var stock_run := a.get_animation(&"run")
	for k in ["idle","act","special","air","crouch"]: kept[k]=a.get_animation(k)
	preload("res://scripts/character_walk.gd").apply(a,"cheeks")
	var baseline := {}
	for mode in ["walk","run"]: baseline[mode]=foot_band(sk,mesh.skin,arrays,soles,a,mode)
	GAIT.apply(a)
	for mode in ["walk","run"]:
		var band := foot_band(sk,mesh.skin,arrays,soles,a,mode)
		print("CHEEKS SOLES ",mode," stock ",baseline[mode]," repaired ",band," (lowest, highest, swing)")
		if not check(band.y-band.x<.013 and band.z-band.y>.020 and band.x>-.004,
			"actual sole dragged, hovered or failed to clear on "+mode): return
	for k in kept:
		if not check(a.get_animation(k)==kept[k],"changed original "+k):return
	var untouched := STOCK.instantiate()
	root.add_child(untouched)
	var npc := untouched.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	if not check(npc.get_animation("run")==stock_run and npc.get_animation("run")!=GAIT.RUN,"shared NPC run was replaced"):return
	bird.queue_free()
	untouched.queue_free()
	await process_frame
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while not g.is_processing() or g.pause==null:await process_frame
	g.start(0,0)
	var p1 = g.player(1)
	var p2 = g.join(2,1)
	if not check(p2!=null and g.play_as(p1,"Cheeks") and g.play_as(p2,"Cheeks"),"need two distinct Cheeks players"):return
	var p = p1.pet
	var q = p2.pet
	var prop_p := (p.model as Node3D).find_child("CheeksIndependentAirHorn",true,false) as MeshInstance3D
	var prop_q := (q.model as Node3D).find_child("CheeksIndependentAirHorn",true,false) as MeshInstance3D
	if not check(prop_p!=null and prop_q!=null and prop_p!=prop_q and prop_p.skin!=null and prop_q.skin!=null,"two playable rigs must each mount the separated skinned horn"):return
	if not check(p!=q and p.anim.get_animation("walk")==GAIT.WALK and q.anim.get_animation("run")==GAIT.RUN,"live portraits didn't mount independent players"):return
	var slab := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(44,1,35)
	col.shape=box
	slab.add_child(col)
	g.add_child(slab)
	slab.position=Vector3(75,261,65)
	p.global_position=slab.position+Vector3.UP*1.1
	q.global_position=slab.position+Vector3(0,1.1,6)
	q.forced={"move":Vector3.ZERO}
	await ticks(20)
	p.forced={"move":Vector3.RIGHT*.25}
	await ticks(22)
	if not check(p.is_on_floor() and p.cur_anim=="walk" and q.cur_anim!="walk","walk or idle-seat isolation"):return
	p.forced={"move":Vector3.RIGHT,"sprint":true}
	await ticks(24)
	if not check(p.cur_anim=="run" and p.anim.speed_scale>.6 and q.cur_anim!="run","fast gait failed or leaked seats"):return
	p.forced={"move":Vector3.LEFT}
	await ticks(18)
	p.forced={"move":Vector3.LEFT*.25}
	await ticks(27)
	print("CHEEKS TURN: ",p.is_on_floor()," ",p.cur_anim," ",p.facing," ",p.velocity," ",p.global_position)
	if not check(p.is_on_floor() and p.cur_anim=="walk" and p.facing.x<-.35,"reversal did not settle back to walk"):return
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(11)
	if not check(not p.is_on_floor() and p.cur_anim=="air","air action got lost"):return
	p.forced={"move":Vector3.ZERO}
	await ticks(115)
	if not check(p.is_on_floor() and p.cur_anim!="run" and p.cur_anim!="walk","stop and land did not settle"):return
	print("CHEEKS GAIT PASS: both weighted toe shells, original NPC/action clips, mirrored seats, walk/run/turn/jump/stop")
	g.queue_free()
	await process_frame
	quit(0)

func foot_band(sk: Skeleton3D,binding: Skin,arrays: Array,soles: Array,a: AnimationPlayer,mode: String) -> Vector3:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var lo := INF
	var hi := -INF
	var lift := INF
	var duty := .52 if mode=="run" else .60
	var duration := a.get_animation(mode).length
	a.play(mode,0.0)
	for side in 2:
		for sample in 15:
			var at := lerpf(.055,duty-.045,sample/13.) if sample<14 else (1.0+duty)*.5
			a.seek(fposmod(at+(.5 if side==0 else 0.),1.0)*duration,true)
			a.advance(0.)
			sk.force_update_all_bone_transforms()
			var xf: Array[Transform3D]=[]
			for i in binding.get_bind_count():
				var id := sk.find_bone(binding.get_bind_name(i))
				xf.append(sk.get_bone_global_pose(id if id>=0 else binding.get_bind_bone(i))*binding.get_bind_pose(i))
			var floor_y := INF
			var width := int(float(b.size())/v.size())
			for id in soles[side]:
				var p := Vector3.ZERO
				for k in width:
					var offset: int=id*width+k
					if w[offset]>.00001:
						p+=(xf[b[offset]]*v[id])*w[offset]
				floor_y=minf(floor_y,p.y)
			if sample<14:
				lo=minf(lo,floor_y)
				hi=maxf(hi,floor_y)
			else:
				lift=minf(lift,floor_y)
	return Vector3(lo,hi,lift)
