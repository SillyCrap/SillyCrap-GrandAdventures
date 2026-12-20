extends SceneTree
## Real Main local split-screen, gamepad events, contact with a Pet and the real IceBlock.
func _initialize() -> void:
	call_deferred(&"run")

func ticks(n: int) -> void:
	for i in n: await physics_frame

func ensure(ok: bool, why: String) -> bool:
	if not ok:
		printerr("CASEY ROPE FAIL: ",why)
		quit(1)
	return ok

func slab(parent: Node3D, where: Vector3, size_: Vector3) -> StaticBody3D:
	var floor_ := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size_
	col.shape = shape
	floor_.add_child(col)
	floor_.position = where
	parent.add_child(floor_)
	return floor_

func place(p, at: Vector3) -> void:
	p.global_position=at
	p.velocity=Vector3.ZERO
	p.forced={}

func tap(device: int, button: JoyButton) -> void:
	var evt := InputEventJoypadButton.new()
	evt.device=device
	evt.button_index=button
	evt.pressed=true
	Input.parse_input_event(evt)
	await ticks(3)
	var release := evt.duplicate() as InputEventJoypadButton
	release.pressed=false
	Input.parse_input_event(release)
	await ticks(2)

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
	var p2 = game.join(2,1)
	if not ensure(p2!=null and game.play_as(p2,"Casey"),"P2 could not play Casey"): return
	var casey = p2.pet
	var friend = p1.pet
	var mid := Vector3(75,260.5,65)
	slab(game,mid-Vector3.UP*.5,Vector3(50,1,50))
	place(casey,mid+Vector3.UP*.12)
	place(friend,mid+Vector3(1.62,.12,0))
	await ticks(15)
	if not ensure(casey.is_on_floor() and friend.is_on_floor() and is_instance_valid(casey._casey_bottle),"Casey or his bottle did not load"): return
	var jug = casey._casey_bottle
	casey.facing=Vector3.RIGHT
	var occluder:=slab(game,mid+Vector3(.88,.8,0),Vector3(.13,1.6,2.6))
	await ticks(2)
	await tap(1,JOY_BUTTON_X)
	if not ensure(casey._casey_arc>=0.0 and jug.strike_progress>=0.0 and jug.trick=="","P2 X triggered neither a swing nor the correct bottle"): return
	await ticks(38)
	if not ensure(friend.squish_t<=.02 and absf(friend.global_position.z-mid.z)<.11,"strike hit through a wall"): return
	occluder.queue_free()
	await ticks(40)
	var old_spot: Vector3=friend.global_position
	var head: Vector3=casey.global_position
	var app = root.get_node("Game")
	var honey: int=app.honey
	await tap(1,JOY_BUTTON_X)
	await ticks(17)
	if not ensure(friend.squish_t>.03 and absf(friend.global_position.z-old_spot.z)>.05 and app.honey==honey
		and casey.global_position.distance_to(head)<.25 and not casey.scooting and casey.glide<=0.0,
		"Casey missed, touched inventory, or used a legacy movement attack"): return
	print("CASEY ROPE PLAYER: bottled arc nudged other seat without stealing honey")
	place(friend,mid+Vector3(7,.14,0))
	await ticks(64)
	var ice = load("res://scripts/props/ice_block.gd").new().build(mid+Vector3(1.74,0,0),Vector3(.5,2.0,1.2))
	game.add_child(ice)
	var breaks := [0]
	ice.smashed.connect(func(): breaks[0] += 1)
	await ticks(2)
	await tap(1,JOY_BUTTON_X)
	await ticks(35)
	if not ensure(breaks[0]==1 and not is_instance_valid(ice) and jug.trick=="","one swing should shatter the real ice once"): return
	await tap(0,JOY_BUTTON_RIGHT_SHOULDER)
	if not ensure(jug.trick=="","P1 RB triggered P2 Casey"): return
	await tap(1,JOY_BUTTON_RIGHT_SHOULDER)
	if not ensure(jug.trick=="flip" and casey.has_meta("special_drink") and casey._casey_arc<0.0,"P2 RB did not use the separate swig"): return
	await ticks(235)
	if not ensure(is_instance_valid(jug) and jug.drinks==1 and jug.trick=="","the swig did not finish or discarded Casey's persistent prop"): return
	print("CASEY ROPE PASS: separate X/RB, seat isolation, clear line-of-sight, PvP, real ice, persistent bottle")
	game.queue_free()
	await process_frame
	quit(0)
