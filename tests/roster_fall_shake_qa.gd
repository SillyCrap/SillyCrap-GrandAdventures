extends SceneTree
## Main roster, real recoverable impact and strictly visual post-recovery motion.
func _initialize() -> void:
	call_deferred(&"run")

func ticks(n: int) -> void:
	for i in n: await physics_frame

func ensure(ok: bool, why: String) -> bool:
	if not ok:
		printerr("ROSTER SHAKE FAIL: ",why)
		quit(1)
	return ok

func slab(parent: Node3D, at: Vector3, size_: Vector3) -> StaticBody3D:
	var floor_ := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=size_
	col.shape=box
	floor_.add_child(col)
	floor_.position=at
	parent.add_child(floor_)
	return floor_

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 360:
		if game.is_processing() and game.pause!=null: break
		await process_frame
	if not ensure(game.pause!=null and game.is_processing(),"Main did not load"): return
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,101)
	if not ensure(p2!=null,"second seat did not join"): return
	var floor_at := Vector3(3000,180,3000)
	slab(game,floor_at-Vector3.UP*.4,Vector3(28,.8,24))
	var count := 0
	for spec in Characters.ALL:
		var label: String=spec.name
		var pl = p1 if label=="Stiffles" else p2
		var other = p2 if pl==p1 else p1
		if not ensure(game.play_as(pl,label),"couldn't choose "+label): return
		var hero = pl.pet
		var idle = other.pet
		idle.revive(floor_at+Vector3(0,.3,-7))
		idle.forced={"move":Vector3.ZERO}
		var ledge:=slab(game,floor_at+Vector3.UP*7.75,Vector3(3,.5,3))
		hero.revive(floor_at+Vector3.UP*8.18)
		hero.forced={"move":Vector3.ZERO}
		await ticks(18)
		if not ensure(hero.is_on_floor() and hero.rig!=null,label+" has no takeoff or ragdoll rig"): return
		var events:=[0]
		hero.event.connect(func(kind): if kind=="got_up": events[0]+=1)
		ledge.queue_free()
		var had_fall:=false
		var began:=false
		var peak:=0.0
		for frame in 300:
			await physics_frame
			had_fall=had_fall or hero.rig.ragdolling
			if hero._recovery_shake_left>0.0:
				if not ensure(events[0]==1 and not hero.rig.ragdolling and idle._recovery_shake_left<=0.0,
					label+" shook too early or affected another seat"): return
				began=true
				peak=maxf(peak,absf(hero.model_root.rotation.z-hero.lean))
			elif began: break
		if not ensure(had_fall and began and peak>.15 and hero.global_position.distance_to(floor_at)<3.0
				and hero._recovery_shake_left<=0.0,label+" missing visible fall, shake or settling"): return
		hero.forced={"jump":true,"hold":true}
		await ticks(1)
		hero.forced={"hold":true}
		await ticks(70)
		if not ensure(hero.is_on_floor() and hero._recovery_shake_left<=0.0 and events[0]==1,
			label+" shook on a normal landing"): return
		print("ROSTER SHAKE: %s rolled %.1f degrees after getting up" % [label,rad_to_deg(peak)])
		count+=1
	print("ROSTER SHAKE PASS: %d of %d" % [count,Characters.ALL.size()])
	game.queue_free()
	await process_frame
	quit(0)
