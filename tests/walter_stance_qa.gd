extends SceneTree
## Real Main, two independent Walters; compare skinned soles and one-seat flight.
func _initialize() -> void:
	call_deferred(&"run")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func check(ok: bool, what: String) -> bool:
	if not ok:
		printerr("WALTER FAIL: ",what)
		quit(1)
	return ok

func shortest_soles(model: Node3D) -> Array[Vector2]:
	var mesh := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bounds: Array[Vector2]=[Vector2(INF,0),Vector2(INF,0)]
	var sample_count := [0,0]
	for v in vertices:
		if absf(v.x)<.10 or v.y>.024:
			continue
		var i := 0 if v.x<0 else 1
		bounds[i].x = minf(bounds[i].x,v.y)
		bounds[i].y += v.z
		sample_count[i] += 1
	for i in 2:
		bounds[i].y /= maxi(1,sample_count[i])
	return bounds

func run() -> void:
	var game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 480:
		if game.is_processing() and game.pause!=null:break
		await process_frame
	if not check(game.pause!=null,"Main never finished setup"):return
	game.start(0,0)
	var s1=game.player(1)
	var s2=game.join(2,1)
	if not check(game.play_as(s1,"Walter") and game.play_as(s2,"Walter"),"two-seat roster"):return
	var p =s1.pet
	var other =s2.pet
	var floor:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(14,1,120)
	col.shape=box
	floor.add_child(col)
	var origin:=Vector3(75,260.5,65)
	floor.position=origin-Vector3.UP*.5
	game.add_child(floor)
	p.global_position=origin+Vector3(-2,.12,-40)
	other.global_position=origin+Vector3(2,.12,-40)
	for pet in [p,other]:
		pet.facing=Vector3.BACK
		pet.prev_yaw=0.0
		pet.model_root.rotation.y=0.0
		pet.forced={"move":Vector3.ZERO}
	await ticks(18)
	if not check(p.is_on_floor() and other.is_on_floor(),"floor contact"):return
	var original: Node3D=(load("res://assets/models/folk/walter.glb") as PackedScene).instantiate()
	var old_soles:=shortest_soles(original)
	original.free()
	var soles:=shortest_soles(p.model)
	var old_gap:=absf(old_soles[0].y-old_soles[1].y)
	var gap:=absf(soles[0].y-soles[1].y)
	if not check(gap<old_gap*.40 and absf(soles[0].x-soles[1].x)<.0025,"neutral stance: %s -> %s" % [old_soles,soles]):return
	var sk: Skeleton3D=p.model.find_children("*","Skeleton3D",true,false)[0]
	var feet: Array[int]=[sk.find_bone("foot.L"),sk.find_bone("foot.R")]
	print("WALTER NEUTRAL: sole offset ",old_gap," -> ",gap," / floor ",soles)
	var gait_max: Array[float]=[]
	for speed: float in [.19,.89]:
		p.forced={"move":Vector3.BACK*speed}
		await ticks(43)
		var gait := "walk" if speed<.3 else "run"
		if not check(p.cur_anim==gait and other.cur_anim=="idle","gait leaked to the other seat"):return
		var samples:=0
		var contact_samples:=0
		var lift_max:=0.0
		var level_max:=0.0
		var stance_slip:=0.0
		var last: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
		var active_before:=[false,false]
		for j in 150:
			await ticks(1)
			var phase: float=p.anim.current_animation_position/p.anim.current_animation_length
			for k in 2:
				var phase_k:=fposmod(phase-.5*k,1.0)
				var ft:=sk.get_bone_global_pose(feet[k])
				# Anchor at the center of a rebuilt sole, below its ankle.
				var local:=sk.get_bone_global_rest(feet[k]).affine_inverse()*Vector3(
					-.18 if k==0 else .18,0.004,soles[k].y)
				var global_v:=sk.to_global(ft*local)
				var active:=phase_k>.15 and phase_k<.42 if gait=="walk" else (phase_k>.075 and phase_k<.205)
				if active:
					contact_samples+=1
					level_max=maxf(level_max,absf(global_v.y-origin.y))
					if active_before[k]:
						stance_slip+=absf(global_v.z-last[k].z)*60.
						samples+=1
				else:
					lift_max=maxf(lift_max,global_v.y-origin.y)
				last[k]=global_v
				active_before[k]=active
		print("WALTER ",gait," contact error ",level_max," lift ",lift_max," average slip ",stance_slip/maxi(1,samples)," n=",samples)
		gait_max.append(level_max)
		if not check(samples>=(35 if gait=="walk" else 10) and contact_samples>=29 and level_max<.05 and lift_max>.026 and stance_slip/maxi(1,samples)<(1.0 if gait=="walk" else 2.0),"flat plant and distinct swing "+gait):return
	p.forced={"move":Vector3.ZERO}
	await ticks(23)
	var initial: float=p.global_position.y
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(8)
	if not check(p.walter_flight==0.0 and p.global_position.y>initial,"first belly hop started flight"):return
	p.forced.jump=true
	await ticks(7)
	if not check(p.walter_flight>0.0 and p.cur_anim=="flap" and other.walter_flight==0.0,"flight, animation or owner regression"):return
	var apex:=0.0
	var peak_kick:=0.0
	var foot_solver:=sk.get_node("WalterAirPaddle")
	for j in 111:
		await ticks(1)
		apex=maxf(apex,p.global_position.y-initial)
		peak_kick=maxf(peak_kick,foot_solver.flutter_cycles)
	print("WALTER FLIGHT apex=",apex," cycles=",peak_kick," left=",p.walter_flight," grounded=",p.is_on_floor())
	if not check(apex>2.3 and peak_kick>1.0 and p.walter_flight==0.0,"flight climb / toes / expiry"):return
	print("WALTER STANCE PASS: two seats, flight measured ",apex," kick cycles ",peak_kick)
	quit()
