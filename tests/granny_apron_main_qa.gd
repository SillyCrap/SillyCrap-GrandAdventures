extends SceneTree
## Native Main; run with --headless --fixed-fps 60 --script tests/belton_ram_rig_qa.gd.
const RAM_KEY := "Granny Ram"

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, label: String) -> bool:
	if not ok:
		printerr("BELTON_RAM_RIG_FAIL ", label)
		quit(1)
	return ok

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func parts(model: Node3D) -> Array[Node]:
	return model.find_children("*","MeshInstance3D",true,false).filter(func(n): return n.skin != null)

func pose_vertex(a: Array, vertex: int, sk: Skeleton3D, skin: Skin) -> Vector3:
	var point: Vector3 = a[Mesh.ARRAY_VERTEX][vertex]
	var out := Vector3.ZERO
	@warning_ignore("integer_division")
	var width: int = a[Mesh.ARRAY_BONES].size()/a[Mesh.ARRAY_VERTEX].size()
	for i in width:
		var at := vertex * width + i
		var index: int = a[Mesh.ARRAY_BONES][at]
		var weight: float = a[Mesh.ARRAY_WEIGHTS][at]
		if weight <= .00001:
			continue
		var bone := sk.find_bone(skin.get_bind_name(index))
		if bone < 0:
			bone = skin.get_bind_bone(index)
		out += (sk.get_bone_global_pose(bone) * skin.get_bind_pose(index) * point) * weight
	return out

func run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if not require(scene != null, "Main scene unavailable"): return
	var game = scene.instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	for i in 480:
		if game.is_processing() and game.pause != null:
			break
		await process_frame
	if not require(game.is_processing() and game.pause != null, "Main did not start"): return
	game.start(0,0)
	var s1 = game.player(1)
	var s2 = game.join(2,1)
	if not require(s1 != null and s2 != null and game.play_as(s1,RAM_KEY) and game.play_as(s2,RAM_KEY), "selecting two playable Grannies"): return
	var p = s1.pet
	var q = s2.pet
	var origin := Vector3(75,260.5,65)
	var floor := StaticBody3D.new()
	var ci := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(36,1,100)
	ci.shape = box
	floor.add_child(ci)
	floor.position = origin - Vector3.UP * .5
	game.add_child(floor)
	for pl in [s1,s2]:
		pl.pet.global_position = origin + Vector3(-6 if pl.slot == 1 else 6,.1,-22)
		pl.pet.forced = {"move":Vector3.ZERO}
	p.model_root.rotation.y = 0.0
	p.facing = Vector3.BACK
	q.facing = Vector3.BACK
	await ticks(17)
	var imported: Node3D = load("res://assets/models/folk/ram.glb").instantiate()
	root.add_child(imported)
	var authored = parts(imported)[0]
	var edited = parts(p.model)[0]
	var mirror = parts(q.model)[0]
	if not require(p != q and edited.mesh != authored.mesh and edited.mesh == mirror.mesh, "skin should be repaired independently of the authored mesh and efficiently shared by mirrors"): return
	var raw: Array = authored.mesh.surface_get_arrays(0)
	var fixed: Array = edited.mesh.surface_get_arrays(0)
	var d_pos := 0.0
	var d_nrm := 0.0
	for i in raw[Mesh.ARRAY_VERTEX].size():
		d_pos = maxf(d_pos, raw[Mesh.ARRAY_VERTEX][i].distance_to(fixed[Mesh.ARRAY_VERTEX][i]))
		d_nrm = maxf(d_nrm, raw[Mesh.ARRAY_NORMAL][i].distance_to(fixed[Mesh.ARRAY_NORMAL][i]))
	print("GRANNY_CANE_MESH position=",d_pos," normal=",d_nrm," floor=",p.is_on_floor(),"/",q.is_on_floor())
	if not require(d_pos < .00006 and raw[Mesh.ARRAY_INDEX] == fixed[Mesh.ARRAY_INDEX]
			and d_nrm < .0004 and p.is_on_floor() and q.is_on_floor(), "cane correction changed authored form or floor support"): return
	var changed := 0
	var distal := -1
	var shaft := -1
	var shaft_distance := INF
	@warning_ignore("integer_division")
	var width: int = raw[Mesh.ARRAY_WEIGHTS].size()/raw[Mesh.ARRAY_VERTEX].size()
	for i in raw[Mesh.ARRAY_VERTEX].size():
		var at: Vector3 = raw[Mesh.ARRAY_VERTEX][i]
		var selected := at.x >= .128 and at.x <= .202 and at.y <= .42 and at.z >= .164 and at.z <= .243
		for j in width:
			if absf(raw[Mesh.ARRAY_WEIGHTS][i*width+j]-fixed[Mesh.ARRAY_WEIGHTS][i*width+j]) > .002:
				var apron := at.z < .145 and absf(at.x) < .220 and at.y < .485
				if not require(selected or apron,"reweighting escaped the cane and lower apron"): return
				if not selected: continue
				changed += 1
		if selected and (distal < 0 or at.y < raw[Mesh.ARRAY_VERTEX][distal].y): distal = i
		if selected and at.distance_squared_to(Vector3(.17,.25,.21)) < shaft_distance:
			shaft_distance = at.distance_squared_to(Vector3(.17,.25,.21))
			shaft = i
	print("GRANNY_CANE_BINDS ",changed," tip=",distal," shaft=",shaft)
	if not require(changed > 200 and distal >= 0 and shaft >= 0, "cane skin correction missing"): return
	var sk: Skeleton3D = p._find_skeleton(p.model)
	var wood_len: float = raw[Mesh.ARRAY_VERTEX][distal].distance_to(raw[Mesh.ARRAY_VERTEX][shaft])
	var baseline := 0.0
	var repaired := 0.0
	var stand: Vector3 = q.global_position
	var standing_collider: Transform3D = p.col.transform
	for phase in [.39,1.0]:
		p.forced = {"move": Vector3.BACK * phase}
		for i in 140:
			await physics_frame
			if i < 24: continue
			sk.force_update_all_bone_transforms()
			var bad := pose_vertex(raw, distal, sk, edited.skin).distance_to(pose_vertex(raw, shaft, sk, edited.skin))
			var good := pose_vertex(fixed, distal, sk, edited.skin).distance_to(pose_vertex(fixed, shaft, sk, edited.skin))
			baseline = maxf(baseline, absf(bad - wood_len))
			repaired = maxf(repaired, absf(good - wood_len))
	if not require(baseline > .025 and repaired < .005 and p.col.transform.is_equal_approx(standing_collider)
			and q.global_position.distance_to(stand) < .025, "cane flex or per-seat/collision invariants"): return
	print("GRANNY_CANE_OK tracks unchanged; source/fixed max deviation m=",baseline,"/",repaired," modified weight slots=",changed)

	if not require(game.play_as(s1,"Belton") and game.play_as(s2,"Belton"), "selecting two playable Beltons"): return
	p = s1.pet
	q = s2.pet
	p.global_position = origin + Vector3(-6,.1,-22)
	q.global_position = origin + Vector3(6,.1,-22)
	p.velocity = Vector3.ZERO
	q.velocity = Vector3.ZERO
	p.model_root.rotation.y = 0.0
	p.facing = Vector3.BACK
	p.forced = {"move":Vector3.ZERO}
	q.forced = {"move":Vector3.ZERO}
	await ticks(17)
	var collider: Transform3D = p.col.transform
	p.forced = {"move":Vector3.BACK*.40}
	await ticks(35)
	if not require(p.cur_anim == "walk" and p.is_on_floor() and q.cur_anim == "idle", "walk, floor support or isolation missing"): return
	var samples := 0
	var drift := 0.0
	var worst_phase := 0.0
	var saw_run := false
	var saw_walk := false
	var last_phase := 0.0
	var old_clip := p.cur_anim as String
	var foot := Vector3.ZERO
	var fresh := true
	sk = p._find_skeleton(p.model)
	var bone := sk.find_bone("foot.L")
	for i in 222:
		p.forced = {"move":Vector3.BACK * (1.0 if i < 165 else .40)}
		await physics_frame
		var clip: String = p.cur_anim
		var phase: float = p.anim.current_animation_position / maxf(.01,p.anim.current_animation_length)
		if clip != old_clip:
			if old_clip == "walk" and clip == "run": saw_run = true
			if old_clip == "run" and clip == "walk": saw_walk = true
			worst_phase = maxf(worst_phase,absf(wrapf(phase-last_phase,-.5,.5)))
		sk.force_update_all_bone_transforms()
		var at: Vector3 = sk.to_global(sk.get_bone_global_pose(bone).origin)
		if not fresh and i > 40 and i < 160 and clip == "run" and phase > .474 and phase < .557 and last_phase > .430:
			drift += absf(at.z-foot.z)*60.0
			samples += 1
		fresh = false
		foot = at
		last_phase = phase
		old_clip = clip
	if not require(samples >= 5 and saw_run and saw_walk and p.is_on_floor() and q.is_on_floor() and p != q
			and q.cur_anim == "idle" and p.col.transform.is_equal_approx(collider), "transition or independent standing collision changed"):return
	print("BELTON_GAIT_METRICS mid-stance drift m/s=",drift/maxi(1,samples)," samples=",samples," largest phase step=",worst_phase)
	if OS.get_environment("BELTON_COMPARE_UNPATCHED") == "":
		if not require(worst_phase < .20 and drift/maxi(1,samples) < 1.25, "clip transfer reset or left stance skating"): return
	print("BELTON_GAIT_OK authored standing silhouette; independent walk/run/walk and grounded collision")
	game.queue_free()
	await process_frame
	quit()
