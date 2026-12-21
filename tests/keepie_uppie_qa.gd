extends SceneTree
## Native live Main cameo and clear plaza footprint. Use a disposable save.

func _initialize()->void:call_deferred("run")

func require(ok: bool, what: String)->bool:
	if not ok:
		printerr("KEEPIE UPPIE FAIL: ",what)
		quit(1)
	return ok

func settle(n: int)->void:
	for i in n:await physics_frame

func run()->void:
	var game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 500:
		if game.pause!=null and game.is_processing():break
		await process_frame
	if not require(game.pause!=null,"Main didn't start"):return
	game.start(0,0)
	var p1=game.player(1)
	var p2=game.join(2,1)
	var game_node=game.folk.get_node_or_null("KeepieUppie")
	if not require(p1 and p2 and game_node,"two seats and a live cameo"):return
	var rope: Node=game.folk.by_name["Pip"].extra.rope
	p1.pet.frozen=true
	p2.pet.frozen=true
	p1.pet.global_position=Vector3(1,1,-4)
	p2.pet.global_position=Vector3(33,10,40)
	await settle(45)
	if not require(is_instance_valid(rope) and game_node._kids.size()==4 and game_node.get_child_count()==5,"one balloon, four kids and jump rope unchanged"):return
	if not require(game_node.find_children("*","CollisionObject3D",true,false).is_empty(),"cameo blocks gameplay"):return
	var high:=0.0
	var rise:=0.0
	var sites: Array[Vector3]=[]
	var min_floor:=INF
	var max_floor:=-INF
	game_node.set_process(false)
	for i in 80:
		game_node._elapsed=float(i)*game_node.BEAT/20.
		game_node._pose()
		var balloon: Vector3=game_node._balloon.global_position
		high=maxf(high,balloon.y)
		if i%20==0:sites.append(balloon)
		for kid in game_node._kids:
			var p:Vector3=kid.global_position
			var trace := PhysicsRayQueryParameters3D.create(Vector3(p.x,2,p.z),Vector3(p.x,-1.5,p.z),1,[p1.pet.get_rid(),p2.pet.get_rid()])
			var hit:=root.get_world_3d().direct_space_state.intersect_ray(trace)
			if not require(not hit.is_empty(),"missing floor along chase path"):return
			min_floor=minf(min_floor,hit.position.y);max_floor=maxf(max_floor,hit.position.y)
			rise=maxf(rise,absf(hit.position.y-p.y))
	if not require(sites.size()==4 and sites[0].distance_to(sites[2])>2.0 and sites[1].distance_to(sites[3])>2.0 and high>1.8,"distinct taps and readable flight"):return
	print("KEEPIE BALLOON 4 taps, max=",high," floor=",min_floor,"..",max_floor," max foot gap=",rise)
	if not require(rise<.35,"plaza mismatch under kids"):return
	game_node.set_process(true)
	p1.pet.global_position=Vector3(25,10,44)
	p2.pet.global_position=Vector3(2,.25,-4)
	p2.pet.velocity=Vector3.ZERO
	p2.pet.forced={"move":Vector3.ZERO}
	await settle(30)
	if not require(game_node.get_child_count()==5,"second seat alone should keep the scene awake"):return
	p2.pet.global_position=Vector3(26,10,44)
	await settle(45)
	if not require(game_node.get_child_count()==0 and is_instance_valid(rope),"far idle scene or unrelated jump rope removed"):return
	print("KEEPIE UPPIE PASS: one decorative balloon, four kids, split proximity, and original jump rope")
	quit()
