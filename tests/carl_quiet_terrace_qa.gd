extends SceneTree
const ROUTE_PATH := "res://scripts/carl_quiet_terrace.gd"

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,reason:String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func footing(pet:CharacterBody3D,xz:Vector2,guess_y:float) -> Dictionary:
	var p:=Vector3(xz.x,guess_y,xz.y)
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.2,p-Vector3.UP*2.2)
	q.exclude=[pet.get_rid()]
	return pet.get_world_3d().direct_space_state.intersect_ray(q)

func walk(pet:CharacterBody3D,waypoint:Vector2) -> bool:
	for t in 240:
		await physics_frame
		var d:=Vector3(waypoint.x-pet.global_position.x,0,waypoint.y-pet.global_position.z)
		if d.length()<.35:
			pet.set("forced",{"move":Vector3.ZERO})
			return true
		pet.set("forced",{"move":d.normalized()})
	return check(false,"Walk stalled near %s going to %s" % [pet.global_position,waypoint])

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null: await process_frame
	game.start(0,9)
	game.join(2,10)
	for j in 25: await physics_frame
	var terrace:=game.find_child("CarlQuietTerrace",true,false) as Node3D
	if not check(terrace!=null,"Terrace was not attached to live Wind-Bell"): return
	var high:Node3D=game.level.high
	var route:Array=load(ROUTE_PATH).ROUTE
	var p1:CharacterBody3D=game.player(1).pet
	var p2:CharacterBody3D=game.player(2).pet
	if not check(p1.char_name=="Stiffles" and p2.char_name=="Larry","Wrong controller test characters: %s / %s" % [p1.char_name,p2.char_name]): return
	var carls:=0
	for npc in game.folk.all:
		if String(npc.char_name).begins_with("Carl"):
			carls+=1
	if not check(carls==1,"Carl must remain one existing NPC, got %d" % carls): return
	p1.global_position=Vector3(route[0].x,high.land_face_y(route[0].x,route[0].y)+.2,route[0].y)
	var floor_samples:=0
	var steepest:=0.0
	for i in route.size()-1:
		var prev:=Vector3.INF
		for k in 21:
			var pt:Vector2=route[i].lerp(route[i+1],k/20.0)
			var found:=footing(p1,pt,high.land_face_y(pt.x,pt.y))
			if not check(not found.is_empty(),"Missing real floor at %s" % pt):return
			var fp:Vector3=found.position
			if prev.is_finite():
				steepest=maxf(steepest,absf(fp.y-prev.y)/Vector2(fp.x-prev.x,fp.z-prev.z).length())
			prev=fp
			floor_samples+=1
	# A horizontal trace through the outer rail must hit a deliberate body.
	print("CARL TERRACE support before live walking ",floor_samples," samples, peak grade ratio=",steepest)
	var rails:=get_nodes_in_group("quiet_terrace_guard")
	if not check(rails.size()>=5,"Missing authored rail guards"):return
	for rail:StaticBody3D in rails:
		var axis:=rail.global_basis.x
		var solid_line:=PhysicsRayQueryParameters3D.create(rail.global_position+Vector3.UP*.30+axis*.18,rail.global_position+Vector3.UP*.30-axis*.18)
		var boundary:=p1.get_world_3d().direct_space_state.intersect_ray(solid_line)
		if not check(not boundary.is_empty() and boundary.collider==rail,"Missing real outer rail collision at %s (hit %s)" % [rail.global_position,boundary]):return
	for pet in [p1,p2]:
		var entry:Vector2=route[0]
		pet.global_position=Vector3(entry.x,high.land_face_y(entry.x,entry.y)+.24,entry.y)
		pet.velocity=Vector3.ZERO
		for j in 15: await physics_frame
		for wp in route.slice(1):
			if not await walk(pet,wp):return
		var arrived:Vector3=pet.global_position
		var reverse:=route.duplicate()
		reverse.reverse()
		for wp in reverse.slice(1):
			if not await walk(pet,wp):return
		print("CARL TERRACE real character round trip ",pet.char_name," via ",arrived)
		pet.global_position=Vector3(-74,79.5,-472)
	print("CARL TERRACE support ",floor_samples," samples, peak grade ratio=",steepest,", guard collision and exactly one Carl")
	quit()
