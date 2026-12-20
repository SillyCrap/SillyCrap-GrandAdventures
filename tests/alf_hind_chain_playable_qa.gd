extends SceneTree
## On the real Main controller, use the repaired model and clean guitar swap.
## A flat temporary floor keeps this test independent of town NPCs and slopes.

func _initialize() -> void:
	call_deferred(&"run")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func check(ok: bool, why: String) -> bool:
	if not ok:
		printerr("ALF HIND CHAIN PLAYABLE FAIL: ",why)
		quit(1)
	return ok

func tick_movement(p, action: StringName, n: int) -> Dictionary:
	var names := {}
	var distance_origin: Vector3 = p.global_position
	var speed := 0.0
	Input.action_press(action)
	for i in n:
		await physics_frame
		speed = maxf(speed,Vector2(p.velocity.x,p.velocity.z).length())
		names[p.cur_anim] = int(names.get(p.cur_anim,0))+1
	Input.action_release(action)
	return {"distance":p.global_position.distance_to(distance_origin),"speed":speed,"clips":names}

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene=game
	for i in 380:
		if game.pause!=null and game.is_processing(): break
		await process_frame
	if not check(game.pause!=null,"Main initialize"): return
	game.start(0,9)
	var slot = game.join(2,10)
	if not check(slot!=null and game.play_as(slot,"Alf"),"P2 must be able to choose Alf"): return
	var p = slot.pet
	var floor_:=StaticBody3D.new()
	floor_.position=Vector3(30,180,20)
	var shape:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(30,.6,28)
	shape.shape=slab
	floor_.add_child(shape)
	game.add_child(floor_)
	p.global_position=Vector3(30,181,20)
	p.velocity=Vector3.ZERO
	await ticks(24)
	if not check(p.is_on_floor(),"Alf did not reach the flat fixture"): return
	if not check(game.folk.by_name["Alf"].hidden_for_player,"Town Alf must step aside"): return
	var walk := await tick_movement(p,&"p2_up",60)
	await ticks(20)
	Input.action_press(&"p2_sprint")
	var run_data := await tick_movement(p,&"p2_up",45)
	Input.action_release(&"p2_sprint")
	await ticks(25)
	if not check(walk.clips.get("walk",0)>=40 and run_data.clips.get("run",0)>=25
			and walk.speed>2.5 and run_data.speed>6.9, "Playable clips or speed wrong: "+str([walk,run_data])):
		return
	Input.action_press(&"p1_action")
	await ticks(2)
	Input.action_release(&"p1_action")
	await ticks(5)
	if not check(p.guitar_visual==null,"P1 action triggered P2 guitar"): return
	Input.action_press(&"p2_action")
	await ticks(2)
	Input.action_release(&"p2_action")
	await ticks(43)
	var v = p.guitar_visual
	if not check(v!=null and v.patched and v.body.mesh==v.repaired and v.prop.visible and v.pose.rear>.95,
			"Real P2 action did not reach upside-down strum pose"):
		return
	var fret: Vector3 = v.prop.transform * Vector3(.24,0,.05)
	var stock: Vector3 = v.prop.transform * Vector3(-.24,0,.05)
	if not check(fret.x < stock.x, "Prop stopped being inverted"):
		return
	var sk: Skeleton3D = v.pose.get_skeleton()
	var rest := sk.get_bone_global_rest(sk.find_bone("root"))
	var pitched := sk.get_bone_global_pose(sk.find_bone("root"))
	var pitch_amount := rest.basis.orthonormalized().get_rotation_quaternion().angle_to(pitched.basis.orthonormalized().get_rotation_quaternion())
	var at: Vector3 = p.global_position
	if not check(p.is_on_floor(),"Playable guitar changes controller ground contact"):
		return
	Input.action_press(&"p2_up")
	await ticks(43)
	Input.action_release(&"p2_up")
	if not check(not v.patched and v.body.mesh==v.original and not v.prop.visible and p.global_position.distance_to(at)>1.2,
			"Moving did not stow the guitar and restore the original body"):
		return
	print("ALF HIND CHAIN PLAYABLE PASS: walk ",walk," run ",run_data,
		"; P2 guitar rears and flips, actor stays grounded, moving stows; P1 has no effect. Latest reported root modifier angle during physics readback: ",pitch_amount)
	game.queue_free()
	await process_frame
	quit(0)
