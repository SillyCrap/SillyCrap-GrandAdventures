extends SceneTree
## Real Main with both independent secret shuttles, repeat in both directions.
## Use a disposable XDG profile. The initial test setup places each pet at
## its assigned dock; after that only native input and cart motion are used.
var game
var failed:=false
var arrived: Array[bool]=[false,false]

func _initialize()->void:call_deferred("run")

func fail(what:String)->void:
	failed=true
	printerr("SECRET CARTS FAIL: ",what)

func quiet(n:Node)->void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children():quiet(child)

func frames(n:int)->void:
	for i in n: await physics_frame

func run()->void:
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 1000:
		if game.pause!=null and game.is_processing():break
		await process_frame
	if not game.pause:fail("Main never started");quit(1);return
	game.start(1,0)
	await frames(15)
	var chasm=game.level.get_node("GoldenHoneyRoute")
	if chasm.secret_lines.size()!=2 or game.level.mine.line_hub.shuttles.size()!=8:
		fail("two new shuttles after the original six expected");quit(1);return
	if chasm.get_node_or_null("FromCliffworks") or chasm.get_node_or_null("FromMountGloom"):
		fail("normal approach still teleports");quit(1);return
	quiet(game)
	for i in 2:
		var p=game.player(i+1).pet
		var line=chasm.secret_lines[i]
		p.set_physics_process(true)
		line.get_meta("wagon").set_physics_process(true)
		ride(i,p,line)
	for tick in 23000:
		if failed or (arrived[0] and arrived[1]):break
		await physics_frame
	if not arrived[0] or not arrived[1]:
		if not failed:fail("return ride did not complete")
	if not failed:print("SECRET CARTS PASS: both routes outbound and return; both players physically boarded and dismounted")
	quit(1 if failed else 0)

func ride(i:int,p,line)->void:
	var wagon=line.get_meta("wagon")
	var a:Vector3=line.get_meta("boarding_a")
	var b:Vector3=line.get_meta("boarding_b")
	var place:Vector3=a+Vector3.UP*.08
	p.revive(place)
	p.global_position=place
	p.velocity=Vector3.ZERO
	p.frozen=false
	p.forced={"move":Vector3.ZERO}
	await frames(15)
	if not p.is_on_floor():fail(str(i)+" starting platform had no floor "+str(p.global_position));return
	for pass_ in 2:
		var dock:=a if pass_==0 else b
		var leave:=b if pass_==0 else a
		var board:Vector3=wagon._cart.global_position
		if not await hop(p,board,true,wagon._cart):
			fail("%s couldn't board cart %d from %s (now %s)"%[p.char_name,i,dock,p.global_position]);return
		var start_y:float=p.global_position.y
		var max_step:=0.
		var prev:Vector3=p.global_position
		for tick in 10400:
			await physics_frame
			if failed:return
			max_step=maxf(max_step,p.global_position.distance_to(prev))
			prev=p.global_position
			if p.global_position.distance_to(wagon._cart.global_position)>2.18 or p.fainted or p.has_meta("passing"):
				fail("%s left cart %d pass %d at distance %.2f and %s"%[p.char_name,i,pass_,wagon._distance,p.global_position]);return
			if wagon.trips==pass_+1 and wagon._locked_at_arrival:break
			if tick%2100==0 or tick==10399:
				print("SECRET CARTS progress ",i," ",pass_," tick ",tick," at ",wagon._distance," speed ",wagon._speed,
					" travel ",wagon.is_traveling," aboard ",wagon.passenger_count," seat ",wagon._cart.to_local(p.global_position))
			if tick==10399:fail("ride timed out: %d:%d"%[i,pass_]);return
		if max_step>1.25 or absf(start_y-p.global_position.y)<270.:
			fail("ride did not travel continuously");return
		if not await hop(p,leave,false,wagon._cart):
			fail("%s couldn't dismount at %s; at %s"%[p.char_name,leave,p.global_position]);return
		print("SECRET CARTS rider=",p.char_name," branch=",i," direction=",pass_," at ",p.global_position," max step=",max_step)
	arrived[i]=true

func hop(p,where:Vector3,mounting:bool,cart:AnimatableBody3D)->bool:
	var surface_y:=where.y
	if not mounting:
		var trace:=PhysicsRayQueryParameters3D.create(where+Vector3.UP*1.0,where-Vector3.UP*.7,1,[p.get_rid(),cart.get_rid()])
		var hit:=root.get_world_3d().direct_space_state.intersect_ray(trace)
		if hit.is_empty() or not hit.collider is StaticBody3D:
			return false
		surface_y=hit.position.y
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":false}
	await physics_frame
	for tick in 105:
		var delta:Vector3=(where-p.global_position).slide(Vector3.UP)
		var vel:Vector3=p.velocity.slide(Vector3.UP)
		var steer:Vector3=(delta*.85-vel*.075).limit_length(.82)
		p.forced={"move":steer,"hold":false}
		if tick>16 and p.is_on_floor() and delta.length()<(.105 if mounting else .43) and (p.global_position.y<where.y+.87 if mounting else absf(p.global_position.y-surface_y)<.42 and p.global_position.distance_to(cart.global_position)>1.72):
			p.forced={"move":Vector3.ZERO}
			await frames(2)
			return true
		await physics_frame
	p.forced={"move":Vector3.ZERO}
	return false
