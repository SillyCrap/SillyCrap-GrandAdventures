extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game); current_scene=game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 6: await physics_frame
	var level: Node3D=game.get("level")
	var club := level.get_node_or_null("BootsAndPantsClub") as Node3D
	if club==null: printerr("No mountain club");quit(1);return
	var high = level.get("high")
	var space := level.get_world_3d().direct_space_state
	var interior_clear := 0
	for x in [-1.05,-.55,.05,1.0,2.45]:
		for z in [-4.67,-3.92,-2.71,-1.61]:
			var base:=club.to_global(Vector3(x,0,z))
			var down:=PhysicsRayQueryParameters3D.create(base+Vector3.UP*.12,base-Vector3.UP*.15,1)
			var floor_hit := space.intersect_ray(down)
			var up:=PhysicsRayQueryParameters3D.create(base+Vector3.UP*.12,base+Vector3.UP*2.04,1)
			if not floor_hit.has("collider") or floor_hit.collider.name!="ClubDeck" or not space.intersect_ray(up).is_empty():
				printerr("Interior clearance failed ",base," floor ",floor_hit);quit(2);return
			interior_clear+=1
	print("CLUB interior PASS ",interior_clear," continuous floor and headroom samples")
	var deepest := 0.0
	var anchored := 0
	for x in [-4.55,-.55,3.33,6.45]:
		for z in [-5.42,3.08]:
			var point:=club.to_global(Vector3(x,-.25,z))
			var soil:float=high.land_face_y(point.x,point.z)
			if point.y-soil>.13:
				anchored+=1
				deepest=maxf(deepest,point.y-soil+.32)
	if anchored<6 or deepest<4.:
		printerr("Cliff support no longer matches the surveyed site");quit(5);return
	print("CLUB supports PASS ",anchored," pier sites touch or embed in sampled terrain; deepest post ",snappedf(deepest,.1)," m")

	if game.player(2)==null: game.join(2,101)
	for i in 5: await physics_frame
	var route := PackedVector2Array([Vector2(94.8,-371.98)])
	for v in club.nav:
		var p:Vector3 = club.to_global(v)
		route.append(Vector2(p.x,p.z))
	var back := route.duplicate();back.reverse()
	for slot in [1,2]:
		var p: CharacterBody3D = game.player(slot).pet
		var other: CharacterBody3D = game.player(3-slot).pet
		other.global_position=Vector3(130,35,-291);other.frozen=true
		p.global_position=Vector3(route[0].x,high.land_face_y(route[0].x,route[0].y)+.12,route[0].y)
		p.velocity=Vector3.ZERO;p.frozen=false
		for i in 7: await physics_frame
		for goal: Vector2 in route.slice(1)+back.slice(1):
			if not await walk(p,goal):
				printerr("P",slot," failed walking to ",goal," @",p.global_position);quit(3);return
		print("CLUB walk P",slot," PASS main trail to connected hall and back; no jump or teleport")
	var q := PhysicsRayQueryParameters3D.create(club.to_global(Vector3(5.3,.52,0.9)),club.to_global(Vector3(8.1,.52,.9)),1)
	var guard := space.intersect_ray(q)
	if not guard.has("collider") or guard.collider.get_parent()!=club:
		printerr("East drop guard missed ",guard);quit(4);return
	print("CLUB guard PASS east terrace drop rail is solid")
	var host: CharacterBody3D=game.player(1).pet
	var visitor: CharacterBody3D=game.player(2).pet
	visitor.frozen=true
	visitor.global_position=Vector3(132,35,-291)
	var trail := [Vector2(105.25,-365.12),Vector2(95,-372),Vector2(86.3,-374.32)]
	host.global_position=Vector3(trail[0].x,high.land_face_y(trail[0].x,trail[0].y)+.13,trail[0].y)
	host.velocity=Vector3.ZERO;host.frozen=false
	for i in 7: await physics_frame
	for goal: Vector2 in [trail[1],trail[2],trail[1],trail[0]]:
		if not await walk(host,goal):
			printerr("Club geometry blocked the original climb ",goal);quit(6);return
	print("CLUB through trail PASS original bend crossed both directions")

	quit()
func walk(p:CharacterBody3D,goal:Vector2)->bool:
	for i in 400:
		await physics_frame
		var v:=goal-Vector2(p.position.x,p.position.z)
		if v.length()<.20:
			p.set("forced",{"move":Vector3.ZERO})
			return p.is_on_floor()
		var aim:=v.normalized()*clampf(v.length()*.55,.30,.76)
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
	for i in p.get_slide_collision_count():
		print("CONTACT ",p.get_slide_collision(i).get_collider()," ",p.get_slide_collision(i).get_normal())
	p.set("forced",{"move":Vector3.ZERO})
	return false
