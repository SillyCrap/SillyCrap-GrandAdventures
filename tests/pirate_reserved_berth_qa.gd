extends "res://tests/pirate_cat_docks_qa.gd"
## Actual Main: local players walk to the reserved berth and back without jumps.
func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game); current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 12: await physics_frame
	var level: Node3D=game.get("level")
	var dock: Node3D=level.get_node("PirateCatDocks")
	var record=load("res://scripts/pirate_cat_docks.gd")
	var ship:=dock.get_node("ReservedPartIIPirateShip")
	var speech:=dock.get_node("CaptainDialogue")
	var high=level.get("high")
	if game.player(2)==null: game.join(2,101)
	for i in 6: await physics_frame
	assert(ship.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(dock.find_children("*","Area3D",true,false).is_empty())
	var start:=Vector2(146.8,-336.)
	for slot in [1,2]:
		var p: CharacterBody3D=game.player(slot).pet
		var idle: CharacterBody3D=game.player(3-slot).pet
		idle.global_position=Vector3(130,35,-291);idle.frozen=true
		p.global_position=Vector3(start.x,high.land_face_y(start.x,start.y)+.15,start.y)
		p.velocity=Vector3.ZERO;p.frozen=false
		for i in 8: await physics_frame
		var revision: int=speech.revision
		var route:=PackedVector2Array()
		for q: Vector3 in dock._nav.slice(0,-1):
			var w: Vector3=dock.to_global(q)
			route.append(Vector2(w.x,w.z))
		for q: Vector2 in [Vector2(6,2.3),Vector2(6,6.65),Vector2(6,10.75),Vector2(9.25,11.1)]:
			route.append(Vector2(dock.position.x,dock.position.z)+q)
		for goal: Vector2 in route:
			if not await walk(p,goal):
				printerr("P",slot," outward failed ",goal," at ",p.global_position);quit(2);return
		for i in 34: await process_frame
		assert(speech.text==record.REPLY and speech.revision==revision+1)
		assert(not p.has_meta("dolphin_ride"))
		var foot:=p.global_position
		var rear:=foot+Vector3(0,.45,0)
		var test:=PhysicsRayQueryParameters3D.create(rear,Vector3(rear.x,rear.y,dock.position.z+16.),1)
		var hit:=level.get_world_3d().direct_space_state.intersect_ray(test)
		assert(hit.has("collider") and hit.collider.get_parent()==dock)
		for i in 20: await process_frame
		assert(speech.revision==revision+1)
		route.reverse()
		for goal: Vector2 in route.slice(1):
			if not await walk(p,goal):
				printerr("P",slot," return failed ",goal," at ",p.global_position);quit(3);return
		print("RESERVED BERTH P",slot," PASS actual trail round-trip, one exact captain line, solid rail, ship unboardable")
	var dolphin:=dock.get_node("OutboundFreightDolphin") as Node3D
	dock.call("_move_dolphin",6.0);var a:=dolphin.global_position
	dock.call("_move_dolphin",21.);var b:=dolphin.global_position
	dock.call("_move_dolphin",32.)
	assert(a.distance_to(b)>40. and not dolphin.visible)
	print("PIRATE RESERVED BERTH PASS scenic freight still clears; no boarding or Part II departure")
	quit()
