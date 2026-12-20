extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game: Node3D=load("res://scenes/main.tscn").instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 8: await physics_frame
	var level:Node3D=game.get("level")
	var room:=level.get_node_or_null("CaseysTumbledownTavern") as Node3D
	if room==null or level.houses[0]!=room or level.get_node_or_null("Market_Inn")!=null:
		printerr("Tavern must replace first closed shell, not coexist");quit(1);return
	var casey=game.get("folk").by_name.get("Casey")
	if not is_instance_valid(casey) or not casey.extra.has("booze") or not casey.home.is_equal_approx(Vector3(-10,0,9)):
		printerr("Real Casey or current rope-jug station was not preserved");quit(2);return
	var actors:=0
	for person in game.get("folk").all:
		if person.role=="casey":actors+=1
	if actors!=1:
		printerr("Casey cast duplicate");quit(2);return
	var space:=level.get_world_3d().direct_space_state
	var checks:=0
	for x in [-1.71,-1.14,-.51,.17,1.21,1.94]:
		for z in [-1.28,-.52,.02,.72,1.34]:
			var a:=room.to_global(Vector3(x,.28,z))
			var ray:=PhysicsRayQueryParameters3D.create(a+Vector3.UP*.125,a-Vector3.UP*.14,1)
			var floor_hit:=space.intersect_ray(ray)
			var ceil_ray:=PhysicsRayQueryParameters3D.create(a+Vector3.UP*.125,a+Vector3.UP*2.31,1)
			if not floor_hit.has("collider") or floor_hit.collider.get_parent()!=room or not space.intersect_ray(ceil_ray).is_empty():
				printerr("Unsupported or blocked tavern point ",a," ",floor_hit);quit(3);return
			if level.snow_ground.cleared_at(a)<.91:
				printerr("Outdoor powder still under the covered room ",a);quit(6);return
			checks+=1
	print("CASEY ROOM PASS ",checks," standing clearance / support points; one Casey with his original jug and home")
	if game.player(2)==null:game.join(2,101)
	for i in 5:await physics_frame
	var points:=PackedVector3Array([Vector3(-.54,.0,4.82)])
	points.append_array(room.nav)
	var reverse:=points.duplicate();reverse.reverse()
	for slot in [1,2]:
		var p:CharacterBody3D=game.player(slot).pet
		var other:CharacterBody3D=game.player(3-slot).pet
		other.frozen=true;other.global_position=Vector3(5.,0.,3.)
		p.global_position=room.to_global(points[0]+Vector3.UP*.12)
		p.velocity=Vector3.ZERO;p.set("forced",{"move":Vector3.ZERO});p.frozen=false
		for i in 8:await physics_frame
		for target in points.slice(1)+reverse.slice(1):
			var dest:=room.to_global(target)
			if not await walk(p,dest):
				printerr("CASEY P",slot," failed at ",target," world ",p.global_position);quit(4);return
		print("CASEY WALK P",slot," PASS plaza, ramp, porch, real tavern doorway, taproom and return; no jump/teleport")
	var host:CharacterBody3D=game.player(1).pet
	var visitor:CharacterBody3D=game.player(2).pet
	visitor.frozen=true;visitor.global_position=Vector3(4.,0.,2.)
	var lane := [Vector3(-9.25,0,7.55),Vector3(-7.34,0,8.24),Vector3(-4.0,0,8.36),Vector3(-2.0,0,11.4)]
	host.global_position=lane[0]+Vector3.UP*.09;host.velocity=Vector3.ZERO;host.frozen=false
	for i in 8: await physics_frame
	for dest:Vector3 in [lane[1],lane[2],lane[3],lane[2],lane[1],lane[0]]:
		if not await walk(host,dest):
			printerr("CASEY plaza cut blocked ",dest);quit(5);return
	print("CASEY PLAZA PASS through route works in both directions")
	quit()

func walk(p:CharacterBody3D,target:Vector3)->bool:
	for i in 460:
		await physics_frame
		var d:=Vector2(target.x-p.position.x,target.z-p.position.z)
		if d.length()<.21:
			p.set("forced",{"move":Vector3.ZERO})
			for settle in 10:
				if p.is_on_floor(): break
				await physics_frame
			return p.is_on_floor() and absf(p.position.y-target.y)<.215
		var a:=d.normalized()*clampf(d.length()*.53,.31,.74)
		p.set("forced",{"move":Vector3(a.x,0.,a.y)})
	for i in p.get_slide_collision_count():
		var c:=p.get_slide_collision(i)
		print("CONTACT ",c.get_collider().get_path()," ",c.get_normal())
	p.set("forced",{"move":Vector3.ZERO})
	return false
