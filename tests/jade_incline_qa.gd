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
	var line = mine.descent
	var path = line.path
	var cart = hub.shuttles[5]
	var one = g.player(1).pet
	var two = g.player(2).pet
	quiet(g)
	for node in [one,two,cart]:
		node.set_physics_process(true)
	print("INCLINE ",cart._len," metres, ",path.size()," samples")
	var pts := PackedVector3Array([mine.MOUTH+Vector3(4,.05,0)])
	for i in path.size():
		var forward: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).slide(Vector3.UP).normalized()
		var p: Vector3 = path[i]+forward.cross(Vector3.UP)*1.88
		pts.append(p)
	pts.append(mine.entry+Vector3.RIGHT*1.79)
	pts.append(mine.entry+Vector3.FORWARD*3.)
	if not OS.get_cmdline_user_args().has("--ride"):
		var back := pts.slice(-9)
		pts=pts.slice(0,5)
		back.reverse()
		walk(one,pts)
		await walk(two,back)
		while not fault and not one.has_meta("arrived"):
			await physics_frame
	else:
		await ride(one,cart)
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
	for tick in 8500:
		await physics_frame
		if tick%600==0:
			print("Ride ",tick," ",p.global_position," at ",cart._distance)
		if p.global_position.distance_to(cart._cart.global_position)>2.1 or p.fainted or p.has_meta("passing"):
			print("LOST RIDER ",tick," ",p.global_position," cart ",cart._cart.global_position)
			fault = true
			return
		if cart.trips==1 and cart._locked_at_arrival:
			# Clear the stay-put lock for a second, reverse-direction ride.
			cart._locked_at_arrival=false
		if cart.trips==2:
			print("RIDE PASS ",p.char_name," ",cart._len," m")
			return
	fault = true


func walk(p: CharacterBody3D,pts: PackedVector3Array) -> bool:
	start_at(p,pts[0]+Vector3.UP*.17)
	for tick in 8: await physics_frame
	for i in pts.size():
		var goal := pts[i]
		if i%80==0: print("Walk ",p.char_name," ",i," ",p.global_position)
		for tick in 150:
			if fault: return false
			var d := (goal-p.global_position).slide(Vector3.UP)
			if d.length()<.28 and absf(p.global_position.y-goal.y)<.64: break
			if tick==149 or p.fainted or p.has_meta("passing") or absf(p.global_position.y-goal.y)>4.:
				print("STOP ",p.char_name," ",i," ",p.global_position," toward ",goal," velocity ",p.velocity)
				for n in p.get_slide_collision_count():
					var hit = p.get_slide_collision(n)
					print("hit ",hit.get_collider().get_path()," ",hit.get_normal())
				fault=true
				return false
			p.forced={"move":d.normalized()*.82}
			await physics_frame
	p.forced={"move":Vector3.ZERO}
	p.set_meta("arrived",true)
	print("WALK PASS ",p.char_name," ",p.global_position)
	return true
