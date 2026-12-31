extends SceneTree
var TOWNS
const TRAVEL=preload("res://scripts/narrator_daughter_travel.gd")
func _initialize():run.call_deferred()
func wait_for(done:Callable,limit:=1000)->bool:
	for i in limit:
		if done.call():return true
		await physics_frame
	return false
func floor_point(game,at:Vector3)->Vector3:
	var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
	var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*2.,1))
	return Vector3.INF if h.is_empty() else h.position+Vector3.UP*.08
func run():
	TOWNS=load("res://scripts/narrator_daughter_towns.gd")
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	if not await wait_for(func():return game.player(1)!=null and game.is_playing() and not game.in_cutscene and not game.player(1).pet.frozen):
		printerr("DESTINATIONS FAIL start");quit(2);return
	var d=game.get_node_or_null("NarratorDaughter")
	var p=game.player(1).pet
	if d==null or not d.available:
		printerr("DESTINATIONS missing actual child");quit(9);return
	var before:int=d.body.get_instance_id()
	var count:=0
	var rows:=[
		["lantern_town",Vector3(0,0,3)],
		["original_lookout",Vector3(0,0,54)],
		["cloud_dock",Vector3(55,32,-58)],
		# Native-verified east shoulder of JadeRoute.EXCHANGE_WALK, not the solid Exchange kettle.
		["jade_mine",Vector3(-38,-205,-118)],
		["wind_bell",Vector3(-97,112,-521)],
		["haunted_mansion",Vector3(-24,159,-688)],
	]
	for row in rows:
		var pos:=floor_point(game,row[1])
		if not pos.is_finite():
			printerr("DESTINATIONS missing floor ",row);quit(3);return
		p.global_position=pos;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
		if row[0]=="jade_mine" and not await wait_for(func():return p.is_on_floor() and not p.frozen,180):
			printerr("DESTINATIONS mine fixture never reached actual supported lane ",p.global_position);quit(12);return
		if not await wait_for(func():return d.travel.town==row[0] and d.travel.phase==TRAVEL.Phase.PRESENT,1200):
			printerr("DESTINATIONS FAIL ",row," ",d.arrival_status()," P1 ",p.global_position);quit(4);return
		if d.body.get_instance_id()!=before or not d.body.visible or d.shadow_active or d.body.global_position.distance_to(p.global_position)<3.2:
			printerr("DESTINATIONS identity or clearance ",row);quit(5);return
		print("DESTINATION PASS ",row[0]," player ",p.global_position," child ",d.body.global_position)
		count+=1
	var first_form:String=d.current_form
	d.mansion_wait=.3
	if not await wait_for(func():return d.current_form!=first_form and d.mansion_glitch<0.,300):
		printerr("DESTINATIONS mansion glitch never completed ",d.arrival_status());quit(10);return
	if d.body.get_instance_id()!=before or d.shadow_active:
		printerr("DESTINATIONS mansion identity");quit(11);return
	print("DESTINATION PASS mansion genuine visual form ",first_form," -> ",d.current_form)
	count+=1
	var map=game.exploration_map
	for row in TOWNS.EXTRA_FLOORS:
		var id:String=row[0]
		if TOWNS.town_at(map,row[1],id)!=id:
			printerr("DESTINATIONS checkpoint classification ",row);quit(6);return
		count+=1
	for id in map._passenger_arrivals:
		if TOWNS.town_at(map,map._passenger_arrivals[id],id)!=id:
			printerr("DESTINATIONS passenger classification ",id);quit(7);return
		count+=1
	if not TOWNS.town_at(map,Vector3(0,0,54),"lantern_town").is_empty() or not TOWNS.town_at(map,Vector3(0,-500,54)).is_empty():
		printerr("DESTINATIONS boundary leak");quit(8);return
	count+=2
	print("NARRATOR DESTINATIONS PASS ",count,"/",count)
	game.queue_free();await process_frame;quit()
