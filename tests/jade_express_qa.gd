extends SceneTree
## Full-size physics world. Only the actors and rail motors under test
## need AI or animation updates during the long rides.
var g
var fault := false

func _initialize() -> void:
	run.call_deferred()


func quiet(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children():
		quiet(child)


func run() -> void:
	seed(49)
	g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause==null or not g.is_processing():
		await process_frame
	g.start(1,0)
	for j in 16: await physics_frame
	var mine = g.level.mine
	var hub = mine.line_hub
	var one = g.player(1).pet
	var two = g.player(2).pet
	var a = hub.shuttles[1]
	var b = hub.shuttles[2]
	quiet(g)
	for node in [one,two,a,b]:
		node.set_physics_process(true)
	print("ROUTES ",a._len," ",a._path[-1]," ",b._len," ",b._path[-1])
	ride(one,a)
	await ride(two,b)
	while not fault and not one.has_meta("arrived"):
		await physics_frame
	g.queue_free()
	await process_frame
	quit(1 if fault else 0)


func start_at(p: CharacterBody3D,pos: Vector3) -> void:
	p.frozen=false
	p.forced={"move":Vector3.ZERO}
	p.revive(pos)
	p.global_position=pos
	p.velocity=Vector3.ZERO


func ride(p: CharacterBody3D,cart: Node3D) -> void:
	start_at(p,cart._cart.global_position+Vector3.UP*.81)
	var rim := false
	for tick in 9100:
		await physics_frame
		if fault: return
		if not rim and cart._cart.to_local(p.global_position).y>.94:
			print("Lift ",p.char_name," ",p.global_position," at ",cart._distance)
			rim=true
		if tick%1200==0:
			print("Ride ",tick," ",p.global_position," at ",cart._distance)
		if p.global_position.distance_to(cart._cart.global_position)>2.1 or p.fainted or p.has_meta("passing"):
			print("LOST RIDER ",tick," ",p.global_position," cart ",cart._cart.global_position)
			fault = true
			return
		if cart.trips==1 and cart._locked_at_arrival:
			print("LANDING ",p.char_name," ",cart._cart.to_local(p.global_position))
			# Clear the stay-put lock for a second, reverse-direction ride.
			cart._locked_at_arrival=false
		if cart.trips==2:
			p.set_meta("arrived",true)
			print("RIDE PASS ",p.char_name," ",cart._len," m")
			return
	fault = true


