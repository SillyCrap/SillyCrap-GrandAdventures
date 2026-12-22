extends SceneTree
## Actual Main terrain plus both real pets; the only starting placement is
## on the existing public road. Thereafter both walk the complete approach,
## through the gate, parade grounds and open buildings, and back without jump.
var game:Node
var _last:Dictionary={}
func _initialize()->void: run.call_deferred()

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null: await process_frame
	game.start(0,0)
	if game.player(2)==null:game.join(2,101)
	for i in 20:await physics_frame
	var camp:Node3D=game.level.get_node_or_null("CheeksChickCamp")
	var high:Node=game.level.high
	var plan=load("res://scripts/chick_camp_landform.gd")
	if camp==null or camp.global_position!=plan.ORIGIN or game.folk.by_name["Cheeks"].routine.size()!=plan.STOPS.size(): 
		printerr("Camp not relocated");quit(1);return
	var fire=game.level.get_node_or_null("CheeksChickCampFire")
	if fire==null or fire.seat_pads.size()!=5:
		printerr("Camp fire missing or unseated");quit(2);return
	var old:Vector3=plan.OLD_CHECKPOINT
	var saves:=root.get_node("Game")
	saves.restore_checkpoints([old.x,old.y,old.z],{"2":[old.x,old.y,old.z],"5":[old.x,old.y,old.z]})
	for slot in [1,2,5]:
		if saves.checkpoint_for(slot).distance_to(fire.checkpoint_position())>.05 or saves.checkpoint_spawn_for(slot).distance_to(fire.seat_pads[slot-1])>.03:
			printerr("Legacy checkpoint not migrated to surveyed seat ",slot);quit(3);return
	print("CAMP SAVE PASS old checkpoint migrated to new exact five pads")
	var pin:Dictionary=game.exploration_map._built.get("chick_camp",{})
	if pin.is_empty() or (pin["at"] as Vector3).distance_to(camp.to_global(Vector3(0,0,12)))>.05 or pin["links"]!=["lantern_pass"]:
		printerr("Camp map pin/connection still points to old town");quit(3);return
	print("CAMP MAP PASS same ID at new highland arrival, continuity with Lantern Pass")
	var old_camp_count=game.level.find_children("CheeksChickCamp","StaticBody3D",true,false).size()
	if old_camp_count!=1:
		printerr("Duplicate camp instances ",old_camp_count);quit(3);return
	var boss=game.folk.by_name["Cheeks"]
	var squad:Array=game.folk.all.filter(func(n):return n.role=="chick" and n.leader==boss)
	if not await verify_drill(boss,squad,plan):
		quit(5);return
	if not await verify_player_rally(boss,squad,plan):
		quit(6);return
	# Reset this test-only discovery after staging the playable rally, so
	# the following real walk, not the fixture placement, charts the camp.
	game.exploration_map._seen.erase("chick_camp")
	var pets:Array[CharacterBody3D]=[game.player(1).pet,game.player(2).pet]
	if not await walk_route(high,camp,pets,plan):
		quit(4);return
	if not game.exploration_map._seen.has("chick_camp"):
		printerr("Physical visit did not chart relocated camp");quit(7);return
	print("CAMP MAP DISCOVERY PASS physical visit charts same saved ID")
	game.queue_free()
	await process_frame
	quit(0)

func verify_drill(boss:Node,squad:Array,plan)->bool:
	if squad.size()!=10 or boss.home.distance_to(plan.START)>.1:
		printerr("Missing original ten-squad or new home");return false
	# Freeze unrelated routines, keep real physical actors and all geometry.
	var saved_modes:Dictionary={}
	saved_modes[boss]=boss.process_mode
	boss.process_mode=Node.PROCESS_MODE_ALWAYS
	boss.victim=null
	for c in squad:
		saved_modes[c]=c.process_mode
		c.process_mode=Node.PROCESS_MODE_ALWAYS
	paused=true
	PhysicsServer3D.set_active(true)
	var counts:Dictionary={}
	var arrived:Dictionary={}
	var completed:=false
	for i in 19000:
		await physics_frame
		if not boss.extra.get("at_stop",false):continue
		var slot:int=boss.routine_i
		var target:Vector3=boss.routine[slot][0]
		if boss.global_position.distance_to(target)>.95:
			printerr("Boss failed real stop ",slot," at ",boss.global_position," vs ",target);break
		if not arrived.has(slot):
			arrived[slot]=true
			print("CAMP DRILL STOP ",slot," ",boss.global_position)
		if boss.routine[slot][1]=="drill":
			var near:=0
			for chick in squad:
				var center:Vector3=plan.DRILL if slot==0 else target-plan.ORIGIN+Vector3(0,0,2.2)
				var mark:Vector3=plan.ORIGIN+plan.formation(chick.extra["drill_slot"],center)
				if chick.global_position.distance_to(mark)<.42 and chick.is_on_floor():near+=1
			counts[slot]=maxi(counts.get(slot,0),near)
		if arrived.size()==boss.routine.size() and slot==0 and counts.get(0,0)==10 and counts.get(4,0)==10 and counts.get(6,0)==10:
			completed=true;break
	paused=false
	for n in saved_modes:n.process_mode=saved_modes[n]
	print("CAMP DRILL COUNTS ",counts," stops ",arrived.size())
	if completed:print("CHICK DRILL PASS original ten complete three real ranks, mess and return")
	return completed

func verify_player_rally(boss:Node,squad:Array,plan)->bool:
	var seat=game.player(2)
	if not game.play_as(seat,"Cheeks") or not boss.hidden_for_player:
		printerr("Could not use actual playable Cheeks");return false
	var caller:CharacterBody3D=seat.pet
	caller.global_position=plan.ORIGIN+Vector3(-3.,.18,.2)
	caller.velocity=Vector3.ZERO
	for i in 20:await physics_frame
	if not caller.is_on_floor():
		printerr("Playable Cheeks cannot stand in new yard");return false
	Input.action_press("p2_action")
	for i in 2:await physics_frame
	Input.action_release("p2_action")
	for i in 150:await physics_frame
	var commanded:=0
	var saluted:=0
	for c in squad:
		var mark:Dictionary=c.extra.get("player_drill",{})
		if not mark.is_empty() and mark.get("caller")==caller:
			commanded+=1
			if mark.get("saluted",false):saluted+=1
	if commanded!=10 or saluted<8:
		printerr("Playable Cheeks rally failed ",commanded," ",saluted);return false
	for i in 350:await physics_frame
	if not squad.all(func(n):return not n.extra.has("player_drill")):
		printerr("Player rally did not expire");return false
	if not game.play_as(seat,"Larry") or not boss.visible:
		printerr("NPC leader failed return from playable slot");return false
	print("CAMP PLAYER RALLY PASS P2 action commanded ",commanded," original chicks and ",saluted," saluted; cooldown releases and Larry returns")
	return true

func walk_route(high:Node,camp:Node3D,pets:Array[CharacterBody3D],plan)->bool:
	var points:=PackedVector3Array()
	# Start on the actual existing path near the turn, not inside camp.
	points.append(Vector3(25.,0.,-390.72))
	var curve:PackedVector3Array=plan.route()
	for i in range(0,curve.size(),8): points.append(curve[i])
	points.append(curve[-1])
	for local in [Vector3(0,0,15),Vector3(0,0,4),Vector3(-12,0,0),Vector3(-20,0,-11.0),camp.DOOR,
		camp.DOOR+Vector3.FORWARD*2.2,camp.DOOR,Vector3(-20,0,-11),Vector3(-10,0,-8),
		Vector3(7,0,-8),Vector3(17,0,-10),Vector3(17,0,-14),Vector3(17,0,-10),Vector3(7,0,-8),
		Vector3(1,0,4),Vector3(0,0,15)]:
		var next:=camp.to_global(local)
		if points[-1].distance_to(next)>.12:points.append(next)
	for i in range(curve.size()-1,-1,-8):
		if points[-1].distance_to(curve[i])>.12:points.append(curve[i])
	points.append(curve[0])
	points.append(Vector3(25.,0.,-390.72))
	for k in 2:
		var p:=pets[k]
		var initial:=points[0]+Vector3(0,0,2.25 if k==1 else 0.)
		initial.y=high.land_face_y(initial.x,initial.z)+.24
		p.global_position=initial
		p.velocity=Vector3.ZERO
		p.frozen=false
		p.set("forced",{"move":Vector3.ZERO})
	for i in 10:await physics_frame
	# Each hero takes the route independently; parked companion stays at
	# the original trail turnout. Neither active hero is repositioned.
	for k in 2:
		var pet:=pets[k]
		pets[1-k].frozen=true
		pet.frozen=false
		for i in range(1,points.size()):
			var goal:=Vector2(points[i].x,points[i].z)
			if not await walk_one(pet,goal,i):return false
		if k==0:
			var park:=points[0]+Vector3(0,0,-2.25)
			if not await walk_one(pet,Vector2(park.x,park.z),points.size()):return false
		print("CAMP WALK PASS ",pet.char_name," ",points.size()-1," grounded waypoints original road→gate→two real barracks→road, no jump")
	return true

func walk_one(p:CharacterBody3D,goal:Vector2,index:int)->bool:
	var best:=INF
	var stale:=0
	for f in 1300:
		await physics_frame
		var d:=goal-Vector2(p.global_position.x,p.global_position.z)
		if d.length()<.27 and p.is_on_floor():
			p.set("forced",{"move":Vector3.ZERO})
			print("CAMP WAYPOINT ",p.char_name," ",index," ",p.global_position)
			return true
		var aim:=d.normalized()*clampf(d.length()*.72,.27,1.0)
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-.02:
			best=d.length();stale=f
		if f-stale>110:
			printerr("CAMP STALL ",p.char_name," route ",index," target ",goal," at ",p.global_position," floor ",p.is_on_floor())
			for j in p.get_slide_collision_count():print("CONTACT ",p.get_slide_collision(j).get_collider()," ",p.get_slide_collision(j).get_normal())
			return false
	return false
