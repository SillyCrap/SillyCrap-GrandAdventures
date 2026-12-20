extends SceneTree

const GAIT := preload("res://scripts/visual/frog_dog_gait.gd")

func _initialize() -> void:
	call_deferred("run")

func valid(ok: bool, desc: String) -> bool:
	if not ok:
		printerr("FROG DOG QA FAILED: ",desc)
		quit(1)
	return ok

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	for key in ["ralph","gomez"]:
		var packed := load("res://assets/models/folk/" + key + ".glb") as PackedScene
		var model := packed.instantiate() as Node3D
		var stock := packed.instantiate() as Node3D
		root.add_child(model)
		root.add_child(stock)
		var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var player := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		var base := stock.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		GAIT.apply(player,sk,key)
		for unchanged in ["idle","air","act","crouch"]:
			if not valid(player.get_animation(unchanged) == base.get_animation(unchanged),key+" changed "+unchanged): return
		for mode in ["walk","run"]:
			var phase := 0.0 if key=="ralph" else .5
			var clip := player.get_animation(mode)
			if not valid(clip!=base.get_animation(mode) and clip.loop_mode == Animation.LOOP_LINEAR,key+" playing stock clip"): return
			var plant := sk.get_bone_global_rest(sk.find_bone("foot.L")).origin.y
			var minimum := INF
			var maximum := -INF
			var spread := 0.0
			var end := PackedVector3Array()
			player.play(mode,0.0)
			for frame in 49:
				player.seek(frame/48.0 * clip.length,true)
				player.advance(0.0)
				var l := sk.get_bone_global_pose(sk.find_bone("foot.L")).origin
				var r := sk.get_bone_global_pose(sk.find_bone("foot.R")).origin
				if frame==0:
					end.append(l)
					end.append(r)
				if frame==48 and not valid(end[0].distance_to(l)<.002 and end[1].distance_to(r)<.002,key+" loop pops"): return
				if frame in range(4,20):
					minimum=minf(minimum,l.y)
				maximum=maxf(maximum,l.y)
				spread=maxf(spread,absf(l.y-r.y))
			print("FOOT ",key," ",mode," plant ",plant," min ",minimum," max ",maximum," L/R span ",spread)
			if not valid(absf(minimum-plant)<.018 and maximum-plant>.065,key+" ankle clearance"): return
			if not valid(spread<.005 if phase==0.0 else spread>.06,key+" wrong phase"): return
		stock.queue_free()
		model.queue_free()
	await process_frame
	var game := Node3D.new()
	root.add_child(game)
	current_scene=game
	var players: Array = []
	for label in ["Ralph", "Gomez"]:
		var pet = (load("res://scripts/pet.gd") as GDScript).new()
		pet.setup(Characters.named(label),"p%d_" % (players.size()+1))
		pet.controlled=true
		game.add_child(pet)
		players.append(pet)
	var pad := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(104,1,104)
	col.shape=box
	pad.add_child(col)
	game.add_child(pad)
	pad.position=Vector3.ZERO
	for current in players:
		var other = players[1] if current==players[0] else players[0]
		var lane := Vector3(-18.0 if current==players[0] else 18.0,0.0,0.0)
		current.global_position=pad.position+lane+Vector3.UP*1.1
		other.global_position=pad.position-lane+Vector3.UP*1.1
		current.velocity=Vector3.ZERO
		other.velocity=Vector3.ZERO
		other.forced={"move":Vector3.ZERO}
		current.forced={"move":Vector3.ZERO}
		await ticks(20)
		current.forced={"move":Vector3.RIGHT*.25}
		await ticks(25)
		if not valid(current.is_on_floor() and absf(current.global_position.y-pad.position.y-.5)<.05 and current.cur_anim=="walk" and other.cur_anim!="walk"
				and not current.anim.get_animation("walk").resource_name.is_empty(),current.char_name+" walk or seat bleed"): return
		current.forced={"move":Vector3.RIGHT,"sprint":true}
		await ticks(25)
		if not valid(current.is_on_floor() and current.cur_anim=="run" and other.cur_anim!="run",current.char_name+" sprint"): return
		current.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
		await ticks(12)
		if not valid(not current.is_on_floor() and current.cur_anim=="air",current.char_name+" jump"): return
		current.forced={"move":Vector3.ZERO}
		await ticks(2)
		current.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
		await ticks(4)
		if not valid(current.velocity.y>0.0,current.char_name+" follow jump"): return
		current.forced={"move":Vector3.ZERO}
		await ticks(120)
		current.global_position=pad.position+lane+Vector3.UP*8.5
		current.velocity=Vector3.ZERO
		var shake := false
		for i in 245:
			await physics_frame
			if current._recovery_shake_left>0.0 and absf(current.model_root.rotation.z)>.049:
				shake=true
				break
		if not valid(shake and other._recovery_shake_left==0.0,current.char_name+" recover shake/seat bleed"): return
		await ticks(42)
		if not valid(current._recovery_shake_left<=0.0,current.char_name+" shake did not settle"): return
		print("PET ",current.char_name," independent seat ground walk, sprint, jump and shake")
	print("FROG DOG QA PASS")
	game.queue_free()
	await process_frame
	quit(0)
