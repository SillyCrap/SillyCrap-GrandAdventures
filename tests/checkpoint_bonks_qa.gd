extends SceneTree
## godot --headless --fixed-fps 60 --script tests/checkpoint_bonks_qa.gd

class CameraStub extends RefCounted:
	var pitch := 0.0
	var yaw := 0.0
	var ahead := Vector3.ZERO
	func snap() -> void: pass

class HostStub extends RefCounted:
	var guest := false
	var level := {"campfires":[]}
	var players := {}
	var notices: Array[int] = []
	func player(slot: int): return players.get(slot)
	func _show_local_notice(seat, _message: String) -> void: notices.append(seat.slot)

func _initialize() -> void: run.call_deferred()

func check(ok: bool, issue: String) -> bool:
	if not ok:
		push_error(issue)
		quit(1)
	return ok

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func add_body(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position = at
	body.add_child(shape)
	root.add_child(body)
	return body

func run() -> void:
	var state = root.get_node("Game")
	var host := HostStub.new()
	var fire = load("res://scripts/props/campfire.gd").new().build(Vector3.ZERO)
	root.add_child(fire)
	host.level.campfires.append(fire)
	var bubble = load("res://scripts/bubble_world.gd").new()
	bubble.setup(host)
	root.add_child(bubble)
	add_body(Vector3(0,-.5,0),Vector3(20,1,20))
	for slot in [1,5]:
		state.seed_checkpoint_for(slot)
		var pet = load("res://scripts/pet.gd").new()
		pet.setup("stiffles","p%d_" % slot)
		pet.position = Vector3(4,.05,slot)
		root.add_child(pet)
		pet.set_physics_process(false)
		var view := Control.new()
		root.add_child(view)
		host.players[slot] = {"slot":slot,"pet":pet,"remote":false,"leaving":false,
			"view":view,"map_notice":view,"route_hint":view,"cam":CameraStub.new()}
	var p1 = host.players[1].pet
	var p5 = host.players[5].pet
	var saved5: Vector3 = state.checkpoint_for(5)
	await frames(3)
	# The save Area should trigger by real overlap even at a side that clears the pot.
	p1.global_position = Vector3(1.22,.03,1.22)
	await frames(5)
	if not check(state.checkpoint_for(1) == fire.checkpoint_position() and state.checkpoint_for(5) == saved5 and bubble.armed.is_empty(),
			"Walk-through did not save only P1, or unintentionally counted as a hit"): return
	p1.velocity = Vector3.DOWN * 8
	p1.move_and_slide()
	bubble.contact(false,p1)
	if not check(bubble.armed.is_empty(), "Landing on ground within trigger should not count"): return
	p1.global_position = Vector3(0,.03,1.34)
	p1.facing = Vector3.BACK
	await frames(2)
	bubble.contact(true,p1)
	if not check(bubble.armed.is_empty(), "Facing away counted as a strike"): return
	p1.facing = Vector3.FORWARD
	var wall := add_body(Vector3(0,.3,.8),Vector3(.25,.6,.1))
	await frames(2)
	bubble.contact(true,p1)
	if not check(bubble.armed.is_empty(), "Strike passed through wall"): return
	wall.queue_free()
	await frames(4)
	bubble.contact(true,p1)
	if not check(bubble.armed.get(1) == fire and p1.checkpoint_strike and host.notices == [1], "Aimed strike did not arm P1"): return
	p5.global_position = Vector3(0,.03,-1.34)
	p5.facing = Vector3.BACK
	await frames(4)
	bubble.contact(true,p5)
	if not check(bubble.visits.is_empty() and host.notices == [1,5] and state.checkpoint_for(5) == fire.checkpoint_position(),
			"Different seats shared a strike sequence or P5 checkpoint failed to update"): return
	# Run native move_and_slide to land on the bowl, then invoke the same
	# contact(false) handler that Pet calls on landing from a deliberate jump.
	p1.global_position = Vector3(0,1.5,0)
	await frames(2)
	for _i in 30:
		p1.velocity = Vector3.DOWN * 8
		p1.move_and_slide()
		if p1.is_on_floor():
			break
		await physics_frame
	if not check(p1.is_on_floor() and absf(p1.position.y - .54) < .025, "Physics body did not land on the solid brazier"): return
	var origin: Vector3 = p1.global_position
	bubble.contact(false,p1)
	if not check(bubble.visits.has(p1) and not bubble.visits.has(p5) and bubble.armed.get(5) == fire
			and bubble.mountain_position(p1).is_equal_approx(origin)
			and state.checkpoint_for(1) == fire.checkpoint_position(), "Second hit did not transfer only P1 or overwrote the save point"): return
	print("CHECKPOINT BONKS PASS: physical bowl landing, directional near strike with wall occlusion, walk-through saving, independent P1/P5, unchanged mountain checkpoint")
	quit()
