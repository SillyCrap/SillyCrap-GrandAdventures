extends SceneTree
## Native Main scenes with five local viewports and real campfire Area3D crossings.
## The isolated plaza is the checkpoint behavior fixture. World coverage is tested separately.
const PATH := "user://five-seat-checkpoint-qa.json"
var session: Node
var game_state: Node
var updates: Array[int] = []

func _initialize() -> void:
	call_deferred(&"run")


func check(value: bool, message: String) -> bool:
	if not value:
		printerr("CHECKPOINT QA FAIL: ",message)
		quit(1)
	return value


func run() -> void:
	session=load("res://scenes/main.tscn").instantiate()
	session.force_mobile_budget=true
	root.add_child(session)
	current_scene=session
	for i in 420:
		if session.pause!=null and session.is_processing(): break
		await process_frame
	if not check(session.pause!=null,"Main did not initialize"):return
	game_state=root.get_node("Game")
	if not check(game_state.CHECKPOINT_PADS.size()==5,"checkpoint pad count"):return
	session.start(4,0)
	if not check(session.players.size()==5 and session.local_split_menu_mode(),"Main did not start five local screens"):return
	if not check(session.join(6,199)==null,"out-of-range seat leaked into the game"):return
	game_state.seat_checkpoint_changed.connect(func(slot: int,_pos: Vector3): updates.append(slot))
	var plaza:=StaticBody3D.new()
	plaza.position=Vector3(1000,380,-1000)
	var floor_shape:=CollisionShape3D.new()
	var broad_floor:=BoxShape3D.new()
	broad_floor.size=Vector3(112,2,46)
	floor_shape.shape=broad_floor
	floor_shape.position.y=-1.0
	plaza.add_child(floor_shape)
	session.add_child(plaza)
	var campfires: Array[Node3D] = []
	var factory = load("res://scripts/props/campfire.gd")
	for i in 6:
		var site: Node3D=factory.new().build(plaza.position+Vector3(-40+i*16.,0,0),3.35)
		if i==5:
			var pads := PackedVector3Array()
			for offset: Vector3 in game_state.CHECKPOINT_PADS:
				pads.append(site.position+Vector3(-offset.x,1.0,offset.z))
			site.set("seat_pads",pads)
		session.add_child(site)
		campfires.append(site)
	for pl in session.players:
		pl.pet.forced={"move":Vector3.ZERO}
		pl.pet.global_position=plaza.position+Vector3((pl.slot-3)*4.0,.2,13)
		pl.pet.velocity=Vector3.ZERO
	await _ticks(12)
	updates.clear()
	var previous: Array[Vector3] = []
	for slot in range(1,6):
		previous.append(game_state.checkpoint_for(slot))
	for slot in [5,1,3,2,4,5]:
		var fire: Node3D=campfires[5] if updates.size()==5 else campfires[slot-1]
		if not await _cross(slot,fire):return
		previous[slot-1]=fire.checkpoint_position()
		for other in range(1,6):
			if not check(game_state.checkpoint_for(other).is_equal_approx(previous[other-1]),
				"P%d crossing changed P%d’s checkpoint" % [slot,other]):return
	if not check(updates==[5,1,3,2,4,5],"entry notifications did not stay on the crossing seat: "+str(updates)):return
	# Use the same pause action that players use, not a simulated state callback.
	var third = session.player(3)
	if not check(session.play_as(third,session.player(1).pet.char_name),"P3 character mirror setup"):return
	var p3 = third.pet
	if not check(p3 != session.player(1).pet and game_state.checkpoint_for(3).is_equal_approx(previous[2]),
		"Same character selection must not share or overwrite seat checkpoints"):return
	p3.forced={"move":Vector3.ZERO}
	p3.global_position=plaza.position+Vector3(8,.2,13)
	session.open_menu(3)
	session.open_menu(4)
	var own_menu = session.menu_for(3)
	own_menu.call("_show","game")
	own_menu.checkpoint_button.pressed.emit()
	if not check(session.menu_for(3)==null and session.menu_for(4)!=null,"Return closed another seat’s menu"):return
	session.menu_for(4).close()
	if not check(p3.global_position.is_equal_approx(game_state.checkpoint_spawn_for(3)),"P3 menu took wrong checkpoint"):return
	var p5 = session.player(5).pet
	p5.global_position=Vector3(plaza.position.x,-490,plaza.position.z)
	p5.velocity=Vector3.DOWN*18.0
	await _ticks(12)
	if not check(p5.global_position.distance_to(game_state.checkpoint_spawn_for(5))<1.2,"P5 fall did not use its second checkpoint"):return
	var save_service = load("res://scripts/save_game.gd")
	if not check(save_service.save(session,PATH),"SAVE could not write isolated test file"):return
	game_state.restore_checkpoints([2,1,0],{})
	if not check(save_service.load_into(session,PATH),"SAVE could not restore the isolated test file"):return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	for i in 5:
		if not check(game_state.checkpoint_for(i+1).is_equal_approx(previous[i]),"Save/resume lost P%d’s checkpoint"%(i+1)):return
	# All five may pass one fire and then respawn simultaneously on separate pads.
	var shared : Node3D = campfires[5]
	for slot in [2,4,3,1]:
		if not await _cross(slot,shared):return
		var passed=session.player(slot).pet
		passed.global_position=plaza.position+Vector3((slot-3)*4.0,.2,-13)
		await _ticks(4)
	var registered_pads: PackedVector3Array=shared.get("seat_pads")
	# Dock arrival may overlap before the ride returns control, without a
	# second Area3D entry after thawing.
	var rider = session.player(4).pet
	var old4: Vector3=game_state.checkpoint_for(4)
	rider.frozen=true
	rider.global_position=campfires[3].global_position+Vector3.UP*.2
	await _ticks(8)
	if not check(game_state.checkpoint_for(4).is_equal_approx(old4),"Transport banked checkpoint before control returned"):return
	rider.frozen=false
	await _ticks(8)
	if not check(game_state.checkpoint_for(4).is_equal_approx(campfires[3].checkpoint_position()),
		"Standing arrival never banked its checkpoint after release"):return
	if not await _cross(4,shared):return
	for pl in session.players:
		pl.pet.respawn()
		if not check(pl.pet.global_position.is_equal_approx(registered_pads[pl.slot-1]),"Custom five-seat pads were not honored"):return
	for a in session.players:
		for b in session.players:
			if a.slot<b.slot and not check(a.pet.global_position.distance_to(b.pet.global_position)>1.40,"Two seats share one spawn pad"):return
	await _ticks(42)
	for pl in session.players:
		if not check(pl.pet.is_on_floor() and pl.pet.global_position.distance_to(game_state.checkpoint_spawn_for(pl.slot))<1.35,
			"Seat %d did not land on its clear pad"%pl.slot):return
	print("FIVE PLAYER CHECKPOINT PASS: isolated crossings, repeat checkpoint, P3 pause return, P5 pit, save restore and five distinct pads at one fire")
	quit()


func _cross(slot: int, fire: Node3D) -> bool:
	var pet = session.player(slot).pet
	var at: Vector3=fire.global_position
	pet.global_position=at+Vector3(0,.18,5.7)
	pet.velocity=Vector3.ZERO
	pet.forced={"move":Vector3.ZERO}
	await _ticks(5)
	pet.forced={"move":Vector3.FORWARD*.68}
	for i in 120:
		await physics_frame
		if game_state.checkpoint_for(slot).is_equal_approx(fire.checkpoint_position()): break
	pet.forced={"move":Vector3.ZERO}
	var good := check(game_state.checkpoint_for(slot).is_equal_approx(fire.checkpoint_position()),"P%d did not trigger fire crossing"%slot)
	pet.global_position=Vector3(1000+(slot-3)*4.0,380.2,-987)
	pet.velocity=Vector3.ZERO
	await _ticks(5)
	return good


func _ticks(ticks: int) -> void:
	for i in ticks:
		await physics_frame
