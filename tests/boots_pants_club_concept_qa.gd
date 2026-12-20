extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 7: await physics_frame
	var level:Node3D=game.get("level")
	var club:=level.get_node_or_null("BootsAndPantsClub") as Node3D
	var high=level.get("high")
	if club==null or not club.has_node("UpperRoomFloor"):
		printerr("Missing concept-scale club");quit(1);return
	var space:=level.get_world_3d().direct_space_state
	var checked:=0
	for cell in [[-1.31,14.41,-7.21,2.31,0.,"LowerHallDeck"],[-.90,14.35,3.72,9.05,0.,"OutdoorDanceDeck"],[-1.34,14.40,-7.21,2.28,3.35,"UpperRoomFloor"],[-1.29,14.42,3.32,5.00,3.35,"FrontBalconyFloor"]]:
		var n:=8; var h:=5
		for x in n:
			for z in h:
				var p:=Vector3(lerpf(cell[0],cell[1],float(x)/(n-1)),cell[4],lerpf(cell[2],cell[3],float(z)/(h-1)))
				var a:=club.to_global(p)
				var down:=PhysicsRayQueryParameters3D.create(a+Vector3.UP*.11,a-Vector3.UP*.19,1)
				var up:=PhysicsRayQueryParameters3D.create(a+Vector3.UP*.11,a+Vector3.UP*2.35,1)
				var floor_hit:=space.intersect_ray(down)
				if not floor_hit.has("collider") or floor_hit.collider.name!=cell[5] or not space.intersect_ray(up).is_empty():
					printerr("Floor or headroom fault at ",p," ",floor_hit);quit(2);return
				checked+=1
		print("CLUB CONCEPT FLOOR PASS ",cell[5]," clear ",snappedf(cell[1]-cell[0],.01)," x ",snappedf(cell[3]-cell[2],.01))
	var anchors:=0
	var deep:=0.0
	for leg in club.support_bottoms:
		var p:Vector3=club.to_global(leg)
		var below:float=high.land_face_y(p.x,p.z)-p.y
		if below<.30:
			printerr("Suspended pier bottom ",p," embeds only ",below);quit(3);return
		anchors+=1;deep=maxf(deep,-leg.y)
	print("CLUB CONCEPT FOUNDATIONS PASS ",anchors," ends pierce bedrock, deepest ",snappedf(deep,.1)," m")
	if game.player(2)==null: game.join(2,101)
	for i in 5: await physics_frame
	var entry:=PackedVector3Array()
	entry.append(Vector3(-8.12,-2.44,10.02))
	entry.append_array(club.nav)
	var deck_path:=PackedVector3Array([Vector3(6.,0.,-1.78),Vector3(2.35,0.,1.45),Vector3(2.35,0.,4.51),Vector3(8.15,0.,6.95),Vector3(13.45,0.,8.59)])
	var up_path:=PackedVector3Array(club.upper_nav)
	var down:=up_path.duplicate();down.reverse()
	var back:=entry.duplicate();back.reverse()
	for slot in [1,2]:
		var p:CharacterBody3D=game.player(slot).pet
		var other:CharacterBody3D=game.player(3-slot).pet
		other.global_position=Vector3(130.,35.,-291.);other.frozen=true
		var start:=Vector2(94.8,-371.98)
		p.global_position=Vector3(start.x,high.land_face_y(start.x,start.y)+.12,start.y)
		p.velocity=Vector3.ZERO;p.frozen=false
		for i in 8: await physics_frame
		for local in entry.slice(1)+deck_path+up_path+down.slice(1)+PackedVector3Array([Vector3(13.45,0.,8.59),Vector3(8.15,0.,6.95),Vector3(2.35,0.,4.51),Vector3(-.15,0.,3.58)])+back.slice(back.size()-5):
			var world:=club.to_global(local)
			if not await walk(p,Vector2(world.x,world.z),world.y):
				printerr("P",slot," failed ",local," goal ",world," at ",p.global_position);quit(4);return
		print("CLUB CONCEPT WALK P",slot," PASS original trail, lower hall, dance deck, upper room, balcony, and return without jumps")
	# Original Summit Camp → Lantern Pass traverse, in both directions.
	var host:CharacterBody3D=game.player(1).pet
	var visitor:CharacterBody3D=game.player(2).pet
	visitor.frozen=true;visitor.global_position=Vector3(132,35,-291)
	var trail := [Vector2(105.25,-365.12),Vector2(95,-372),Vector2(86.3,-374.32)]
	host.global_position=Vector3(trail[0].x,high.land_face_y(trail[0].x,trail[0].y)+.13,trail[0].y)
	host.velocity=Vector3.ZERO;host.frozen=false
	for i in 7: await physics_frame
	for goal: Vector2 in [trail[1],trail[2],trail[1],trail[0]]:
		if not await walk(host,goal,high.land_face_y(goal.x,goal.y)):
			printerr("Original climb hit a new blocker at ",goal);quit(5);return
	print("CLUB CONCEPT MAIN TRAIL PASS both directions")
	for pair in [[Vector3(16.97,.49,7.8),Vector3(18.18,.49,7.8)],[Vector3(6.9,3.88,4.11),Vector3(6.9,3.88,5.84)]]:
		var q:=PhysicsRayQueryParameters3D.create(club.to_global(pair[0]),club.to_global(pair[1]),1)
		var collide:=space.intersect_ray(q)
		if not collide.has("collider") or collide.collider.get_parent()!=club:
			printerr("Drop edge unguarded ",pair," ",collide);quit(6);return
	print("CLUB CONCEPT GUARDS PASS outside deck and open balcony")
	quit()
func walk(p:CharacterBody3D,goal:Vector2,y:float)->bool:
	for i in 700:
		await physics_frame
		var v:=goal-Vector2(p.position.x,p.position.z)
		if v.length()<.22:
			p.set("forced",{"move":Vector3.ZERO})
			return p.is_on_floor() and absf(p.global_position.y-y)<.44
		var aim:=v.normalized()*clampf(v.length()*.54,.33,.80)
		p.set("forced",{"move":Vector3(aim.x,0.,aim.y)})
	for i in p.get_slide_collision_count():
		var h:=p.get_slide_collision(i)
		print("CONTACT ",h.get_collider()," ",h.get_normal())
	p.set("forced",{"move":Vector3.ZERO})
	return false
