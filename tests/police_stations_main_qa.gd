extends SceneTree
## One real Main: both station approaches, one paid local gag per player,
## original through climb, and the actual snowy ridge cart/snowman loop.
func _initialize():run.call_deferred()
func run():
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 18:await physics_frame
	var station=game.level.get_node_or_null("TwoSpoonsIceCream")
	var ridge=game.level.high.get_node_or_null("SnowyRidgeOutpost")
	assert(station and ridge and station.has_node("TwoSpoonsTrailSign") and ridge.has_node("HoneyPatrolTrailSign"))
	assert(game.folk.patrol and game.folk.patrol.LOOP.size()>3)      # (Brock's own round, through the town as it is today)
	assert(game.exploration_map._built.has("two_spoons") and game.exploration_map._built.has("snowy_ridge_outpost"))
	assert(not game.exploration_map._seen.has("two_spoons"))
	var local=station.get_node("LocalHoneyCounterService")
	var lane=ridge.get_node("RidgeSnowPatrolLoop");var yard=ridge.get_node("RidgeSnowYard")
	var ridge_service=ridge.get_node("RidgeHoneyCounterService")
	var g=root.get_node("Game");g.gold=3;g.add_gold(3,2)      # (everybody has their own purse)
	var bog_route:=PackedVector3Array()
	for xz:Vector2 in [Vector2(-147.7,-35),Vector2(-152,-41.5),Vector2(-154.1,-41.85),Vector2(-156.5,-41.54),Vector2(-158.15,-41.30),Vector2(-159.03,-41.03)]:
		bog_route.append(Vector3(xz.x,station.terrain.ground_y(xz.x,xz.y),xz.y))
	for slot in [1,2]:
		var pet=game.player(slot).pet;var other=game.player(3-slot).pet
		other.revive(Vector3(-138,-31,-25));other.frozen=true
		pet.revive(bog_route[0]+Vector3.UP*.12);pet.frozen=false
		for i in 9:await physics_frame
		for goal in bog_route:
			if not await walk(pet,goal):printerr("BOG STATION WALK ",slot," ",pet.global_position," -> ",goal);quit(2);return
		# Buy with the real player's input; hold the other seat unchanged.
		other.frozen=false;other.set("forced",{"move":Vector3.ZERO})
		var gold_before:int=g.gold_for(slot);var others:int=g.gold_for(3-slot)
		pet.set("forced",{"move":Vector3.ZERO,"interact":true})
		for i in 8:await physics_frame
		if not pet.frozen or other.frozen or g.gold_for(slot)!=gold_before-1 or g.gold_for(3-slot)!=others:printerr("BOG PAY FAIL ",slot);quit(3);return
		for i in ceili(local.Toss.TOTAL*Engine.physics_ticks_per_second)+12:await physics_frame
		if pet.frozen or other.frozen or pet.has_meta(local.META):printerr("BOG RELEASE FAIL ",slot);quit(4);return
		var back:=bog_route.duplicate();back.reverse()
		for goal in back:
			if not await walk(pet,goal):printerr("BOG RETURN ",slot," ",pet.global_position," -> ",goal);quit(5);return
		print("BOG PASS P",slot," trail → station; paid actual 1 gold; two seconds' cart gag; return; other seat free")
	assert(local.paid_count==2 and local.release_count==2 and game.exploration_map._seen.has("two_spoons"))
	var high=game.level.high
	var street=ridge.get_node("CrookedMainStreet")
	var road:=Vector3(-139.94,high.land_face_y(-139.94,-528.91),-528.91)
	for slot in [1,2]:
		var pet=game.player(slot).pet;var other=game.player(3-slot).pet
		other.revive(Vector3(0,.3,5));other.frozen=true
		pet.revive(road+Vector3.UP*.14);pet.frozen=false
		for i in 8:await physics_frame
		var path:PackedVector3Array=ridge.path.duplicate();var back=path.duplicate();back.reverse()
		for goal in path+back.slice(1):
			if not await walk(pet,goal):printerr("RIDGE POST FAIL ",slot," ",pet.global_position," -> ",goal);quit(6);return
		var complete:=PackedVector3Array([road,street.road[0],street.road[1]])
		complete.append_array(lane.approach)
		for goal in complete:
			if not await walk(pet,goal):printerr("RIDGE PATROL COURT FAIL ",slot," ",pet.global_position," -> ",goal);quit(7);return
		# The new counter is on this already-tested approach. Wait for the real
		# cart milk stop, then buy using actual player input and each seat's purse.
		pet.set("forced",{"move":Vector3.ZERO});other.frozen=false;other.set("forced",{"move":Vector3.ZERO})
		for i in 2400:
			if lane.active and not lane.running and lane.wait>3.:break
			await physics_frame
		assert(lane.active and not lane.running and lane.wait>3.)
		var gold_before:int=g.gold_for(slot);var others:int=g.gold_for(3-slot)
		pet.set("forced",{"move":Vector3.ZERO,"interact":true})
		for i in 8:await physics_frame
		assert(pet.frozen and not other.frozen and g.gold_for(slot)==gold_before-1 and g.gold_for(3-slot)==others)
		pet.set("forced",{"move":Vector3.ZERO})
		for i in 134:await physics_frame
		assert(not pet.frozen and not other.frozen and not pet.has_meta(ridge_service.META))
		assert(pet.global_position.distance_to(ridge_service.counter_point())<.6)
		other.frozen=true
		complete.append(yard._seat(yard.CENTER))
		back=complete.duplicate();back.reverse()
		for goal in [complete[-1]]+Array(back.slice(1)):
			if not await walk(pet,goal):printerr("RIDGE PATROL COURT FAIL ",slot," ",pet.global_position," -> ",goal);quit(7);return
		for xz:Vector2 in [Vector2(-144.0,-524.18),Vector2(-139.94,-528.91),Vector2(-135.,-534.27)]:
			var goal:=Vector3(xz.x,high.land_face_y(xz.x,xz.y),xz.y)
			if not await walk(pet,goal):printerr("THROUGH CLIMB FAIL ",slot);quit(8);return
		print("RIDGE PASS P",slot," climb → existing post and patrol court → original climb, no jump")
	assert(ridge_service.paid_count==2 and ridge_service.release_count==2)
	# Keep one hero at the court observation spot. The actual physics
	# process drives the patrol actor and the original snowman script.
	var p=game.player(1).pet;p.revive(lane.approach[-1]+Vector3.UP*.1);p.frozen=true
	var parked_checked:=false
	var kid_margin:=INF
	var mule_margin:=INF
	for i in 3900:
		await physics_frame
		if not lane.active or not is_instance_valid(yard.snowman):continue
		if not lane.running:
			parked_checked=true
			assert(lane.rebuild_safe(yard.snowman.global_position))
		for kid in yard._kids:
			var child:Vector3=kid.global_position
			var wagon:Vector3=lane.wagon_root.global_position
			var mule:Vector3=lane.draft.global_position
			kid_margin=minf(kid_margin,Vector2(child.x-wagon.x,child.z-wagon.z).length())
			mule_margin=minf(mule_margin,Vector2(child.x-mule.x,child.z-mule.z).length())
	assert(parked_checked and kid_margin>1.42 and mule_margin>.84)
	if lane.loops<2 or lane.crushes<2 or lane.refills<2 or yard.snowman.built<2:
		printerr("LIVE CART FAILED loops ",lane.loops," crushes ",lane.crushes," refills ",lane.refills);quit(9);return
	print("LIVE RIDGE PATROL PASS ",lane.loops," laps, ",lane.crushes," snowman crushes and ",lane.refills," milk stops")
	game.queue_free();await process_frame;quit()
func walk(p,dest:Vector3)->bool:
	var best:=INF;var since:=0
	for i in 800:
		await physics_frame
		var d:=Vector2(dest.x-p.global_position.x,dest.z-p.global_position.z)
		if d.length()<.33 and absf(p.global_position.y-dest.y)<.75 and p.is_on_floor():
			p.set("forced",{"move":Vector3.ZERO});return true
		var m:=d.normalized()*clampf(d.length()*.56,.30,.74);p.set("forced",{"move":Vector3(m.x,0,m.y)})
		if d.length()<best-.015:best=d.length();since=i
		if i-since>120:break
	for i in p.get_slide_collision_count():
		var c=p.get_slide_collision(i);printerr("CONTACT ",c.get_collider()," / ",c.get_normal())
	return false
