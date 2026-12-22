extends SceneTree
## Actual assembled Main. Walk to the public mine entrance via the
## high-mountain trail and Frostbite spur. No teleport once a route begins.
var g
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func quiet(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children():
		quiet(child)

func check(ok: bool, caption: String) -> void:
	print("MINE WAYFINDING ", "PASS " if ok else "FAIL ", caption)
	if not ok: failures += 1

func route(knots: Array, high) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in knots.size()-1:
		var a: Vector2 = knots[i]
		var b: Vector2 = knots[i+1]
		var pieces := maxi(1,ceili(a.distance_to(b)/3.0))
		for j in pieces:
			var v := a.lerp(b,float(j)/pieces)
			out.append(Vector3(v.x,high.land_face_y(v.x,v.y),v.y))
	var end: Vector2 = knots[-1]
	out.append(Vector3(end.x,high.land_face_y(end.x,end.y),end.y))
	return out

func place(p: CharacterBody3D,at: Vector3) -> void:
	p.frozen = false
	p.forced = {"move":Vector3.ZERO}
	p.revive(at+Vector3.UP*.14)
	p.global_position = at+Vector3.UP*.14
	p.velocity = Vector3.ZERO

func walk(p: CharacterBody3D, goals: PackedVector3Array, caption: String, stage:=true) -> bool:
	if stage:
		place(p,goals[0])
		for t in 10:await physics_frame
	for i in goals.size():
		var goal := goals[i]
		for t in 200:
			var d := (goal-p.global_position).slide(Vector3.UP)
			if d.length() < .32 and absf(p.global_position.y-goal.y)<.85: break
			if t == 199 or p.fainted or p.has_meta("passing") or absf(p.global_position.y-goal.y)>4.:
				print("ROUTE STALL ", caption," ",i," at ",p.global_position," toward ",goal," on_floor ",p.is_on_floor())
				for j in p.get_slide_collision_count():
					var hit = p.get_slide_collision(j)
					print("CONTACT ",hit.get_collider().get_path()," normal ",hit.get_normal())
				check(false,caption)
				return false
			p.forced={"move":d.normalized()*.8}
			await physics_frame
		if i%18==0: print("WALK ",caption," waypoint ",i,"/",goals.size()," at ",p.global_position)
	p.forced={"move":Vector3.ZERO}
	check(true,caption)
	return true

func run() -> void:
	g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g);current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(1,0)
	for i in 16:await physics_frame
	var high = g.level.high
	var mine = g.level.mine
	var one = g.player(1).pet
	var two = g.player(2).pet
	quiet(g)
	for pet in [one,two]:pet.set_physics_process(true)
	var spur: Array = []
	for v in high.MINE_SPUR:spur.append(Vector2(v.x,v.y))
	var from_east: Array = [Vector2(17,-739.65),Vector2(-10,-742),Vector2(-24,-739)]
	from_east.append_array(spur)
	var line := route(from_east,high)
	# Follow the real rail bore's public threshold onto the first flat
	# loading lane without moving/calling the cart or crossing a gate.
	line.append(mine.MOUTH+Vector3(-1.5,.02,1.70))
	line.append(mine.MOUTH+Vector3(-4.2,.02,1.70))
	var reversed := line.duplicate();reversed.reverse()
	# Real actor-only walking each way. No re-placement between outbound
	# and return legs. Stage the other hero only at the start of its test.
	for pet in [one,two]:
		if await walk(pet,line,pet.char_name+" main trail to signed mine entrance"):
			check(pet.global_position.distance_to(line[-1])<.9,pet.char_name+" inside ordinary loading lane")
			await walk(pet,reversed,pet.char_name+" continuous return to main trail",false)
		pet.set_physics_process(false)
		pet.collision_layer=0 # parked test actor must not obstruct the other
	# Signs are installed by JadeMine in live assembled Main.
	var signs: Node3D = mine.get_node_or_null("PublicMineWayfinding")
	check(signs!=null and signs.get_child_count()>=10,"public mine marker signs installed in real world")
	if signs:
		for post in signs.get_children():
			var p:Vector3=post.global_position
			check(absf(p.y-high.land_face_y(p.x,p.z))<.08,str(post.name)+" planted in actual terrain")
			check(not post.get_children().any(func(n):return n is StaticBody3D),str(post.name)+" render-only, no hidden walls")

	print("MINE WAYFINDING FAILURES=",failures)
	g.queue_free();await process_frame;quit(int(failures>0))
