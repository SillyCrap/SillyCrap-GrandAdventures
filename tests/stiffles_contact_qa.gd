extends SceneTree
const SOURCE := preload("res://assets/models/stiffles.glb")
const CONTACT := preload("res://animations/walk/stiffles_player_contact.res")
const RUN := preload("res://animations/stiffles_run.tres")
const FEET := ["FL","FR","BL","BR"]
func _initialize() -> void: call_deferred(&"run")

func ensure(ok: bool, reason: String) -> bool:
	if not ok:
		printerr("STIFFLES CONTACT FAIL: ",reason)
		quit(1)
	return ok

func ticks(n: int) -> void:
	for i in n: await physics_frame

func probe() -> bool:
	var model:=SOURCE.instantiate() as Node3D
	root.add_child(model)
	var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	load("res://scripts/character_walk.gd").apply(ap,"stiffles")
	var lib:=ap.get_animation_library(&"").duplicate() as AnimationLibrary
	lib.add_animation(&"contact_qa",CONTACT)
	ap.remove_animation_library(&"")
	ap.add_animation_library(&"",lib)
	var weights := [[],[],[],[]]
	for item in model.find_children("*","MeshInstance3D",true,false):
		var node := item as MeshInstance3D
		var skin := node.skin
		if skin==null:continue
		var lookup := PackedInt32Array()
		for k in skin.get_bind_count():
			var bone := sk.find_bone(skin.get_bind_name(k))
			lookup.append(bone if bone>=0 else skin.get_bind_bone(k))
		for surface in node.mesh.get_surface_count():
			var mesh_data := node.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array=mesh_data[Mesh.ARRAY_VERTEX]
			var joints: PackedInt32Array=mesh_data[Mesh.ARRAY_BONES]
			var skin_weights: PackedFloat32Array=mesh_data[Mesh.ARRAY_WEIGHTS]
			if joints.is_empty():continue
			var width:=int(float(joints.size())/verts.size())
			for k in range(0,verts.size(),3):
				if verts[k].y>-.488: continue
				for j in width:
					var q := k*width+j
					if skin_weights[q]<.35 or lookup[joints[q]]<0:continue
					var bone_name := String(sk.get_bone_name(lookup[joints[q]]))
					var foot := FEET.find(bone_name.trim_suffix("_hoof"))
					if foot>=0:
						weights[foot].append([verts[k],joints.slice(k*width,(k+1)*width),skin_weights.slice(k*width,(k+1)*width),skin,lookup])
	var pre := []
	var old_x := 0.0
	var new_x := 0.0
	var sole_delta := 0.0
	var z_delta := 0.0
	var head_delta := 0.0
	var stride := ap.get_animation(&"walk").length
	for gait in [&"walk",&"contact_qa"]:
		ap.play(gait,0)
		for frame in 49:
			var at := float(frame)/48.0
			ap.seek(at*stride,true)
			ap.advance(0)
			var row := []
			var head := sk.get_bone_global_pose(sk.find_bone("head")).origin
			for i in 4:
				var bone := sk.find_bone(FEET[i]+"_hoof")
				var neutral := sk.get_bone_global_rest(bone).origin
				var hoof := sk.get_bone_global_pose(bone).origin
				if gait==&"walk":
					var contact := absf(hoof.y-neutral.y)<.004
					if contact: old_x=maxf(old_x,absf(hoof.x-neutral.x))
					row.append([contact,hoof,sole_y(sk,weights[i]) if contact else 0.0])
				else:
					var previous: Array = pre[frame][0][i]
					var prior_hoof: Vector3=previous[1]
					z_delta=maxf(z_delta,absf(hoof.z-prior_hoof.z))
					if previous[0]:
						new_x=maxf(new_x,absf(hoof.x-neutral.x))
						sole_delta=maxf(sole_delta,absf(sole_y(sk,weights[i])-float(previous[2])))
			if gait==&"walk":
				pre.append([row,head])
			else:
				head_delta=maxf(head_delta,head.distance_to(pre[frame][1]))
	var sizes := weights.map(func(x):return x.size())
	print("STIFFLES NATIVE stance x peak ",old_x," -> ",new_x," sole height delta ",sole_delta," forward delta ",z_delta," head delta ",head_delta," samples ",sizes)
	model.queue_free()
	return sizes.min()>3 and old_x>.04 and new_x<old_x*.25 and sole_delta<.012 and z_delta<.008 and head_delta<.0001

func sole_y(sk: Skeleton3D, samples: Array) -> float:
	var low := INF
	for sample in samples:
		var vert: Vector3=sample[0]
		var skin: Skin=sample[3]
		var lookup: PackedInt32Array=sample[4]
		var out:=Vector3.ZERO
		for i in sample[1].size():
			var j: int=sample[1][i]
			if sample[2][i]<=0.0 or lookup[j]<0:continue
			out+=(sk.get_bone_global_pose(lookup[j])*skin.get_bind_pose(j)*vert)*sample[2][i]
		low=minf(low,out.y)
	return low

func run() -> void:
	if not ensure(probe(),"floor contact, front/back stride or art pose regressed"):return
	await process_frame
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null: await process_frame
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,1)
	if not ensure(p2!=null and p1.pet.who=="stiffles","could not start real Stiffles and slot 2"):return
	var goat = p1.pet
	var partner = p2.pet
	if not ensure(goat.anim.get_animation("walk")==CONTACT and goat.anim.get_animation("run")==RUN and goat.anim.has_animation("headbutt"),"incorrect playable clip package"):return
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(55,1,36)
	shape.shape=box
	floor.add_child(shape)
	game.add_child(floor)
	floor.position=Vector3(75,260,65)
	goat.global_position=floor.position+Vector3.UP*1.2
	partner.global_position=floor.position+Vector3(0,1.2,5)
	partner.forced={"move":Vector3.ZERO}
	await ticks(18)
	goat.forced={"move":Vector3.RIGHT*.30}
	await ticks(26)
	if not ensure(goat.is_on_floor() and goat.cur_anim=="walk" and partner.cur_anim!="walk","walk or ownership failed"):return
	goat.forced={"move":Vector3.RIGHT,"sprint":true}
	await ticks(30)
	if not ensure(goat.cur_anim=="run","authored run not selected"): return
	goat.forced={"move":Vector3.ZERO}
	await ticks(12)
	goat.forced={"move":Vector3.ZERO,"action":true,"action_held":true}
	await ticks(2)
	goat.forced={"move":Vector3.ZERO,"action_held":true}
	await ticks(20)
	if not ensure(goat.winding,"charge did not wind"):return
	goat.forced={"move":Vector3.ZERO}
	await ticks(5)
	if not ensure(goat.charging>.05 and partner.charging<=0.0,"charge or seat isolation failed"):return
	await ticks(93)
	goat.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(13)
	if not ensure(not goat.is_on_floor() and goat.cur_anim=="air","air clip lost"):return
	print("STIFFLES CONTACT PASS: weighted four-hoof test, real Main walk/run/charge/jump, two-seat isolation")
	game.queue_free()
	await process_frame
	quit(0)
