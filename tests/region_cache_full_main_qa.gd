extends SceneTree
## Exact assembled Main source proof. Only test harness, no game-side instrumentation.
var CACHE
var SAVE
var LANTERN
var JADE
var BOG
var checks:=0
var bad:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String)->bool:
	checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label);return ok
func frames(n:int):
	for i in n:await physics_frame
func _visit(n:Node,land_roots:Array,admitted:Array):
	if n.has_meta("land"):land_roots.append(n)
	if n.has_meta("region_cache_geometry") or n.has_meta("region_cache_scatter"):admitted.append(n)
	for child in n.get_children():_visit(child,land_roots,admitted)
func probe(space:PhysicsDirectSpaceState3D,land,p:Vector2,label:String):
	var y:float=land.ground_y(p.x,p.y)
	var ray=PhysicsRayQueryParameters3D.create(Vector3(p.x,y+2.5,p.y),Vector3(p.x,y-2.5,p.y),1)
	var hit=space.intersect_ray(ray)
	print("ROUTE_RAY ",label," at=",p," plan_y=",y," hit=",hit.get("position",Vector3.INF))
	check(not hit.is_empty() and absf(hit.position.y-y)<2.5,"registered native route floor "+label)
func _run():
	CACHE=load("res://tools/land/region_bake_cache.gd")
	SAVE=load("res://scripts/save_game.gd")
	LANTERN=load("res://scripts/world/lantern_land.gd")
	JADE=load("res://scripts/world/jade_land.gd")
	BOG=load("res://scripts/world/bog_land.gd")
	var opt=OS.get_environment("GAD_REGION_CACHE_PROOF")=="1"
	check(not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://save.json"),"disposable data and no previous legacy save")
	var start=Time.get_ticks_usec()
	var main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	print("REGION_FULL_MAIN_READY_US ",Time.get_ticks_usec()-start," optin=",opt)
	await frames(20)
	var level=main.level
	var land_roots:Array=[];var admitted:Array=[]
	_visit(level,land_roots,admitted)
	var identified:=0
	var expected=["lantern","jade","bog"]
	if "--expanded-regions" in OS.get_cmdline_user_args():expected.append_array(["farm","dock"])
	if "--stump-region" in OS.get_cmdline_user_args():expected.append("stump")
	for region in expected:
		var piece=load(CACHE.REGIONS[region])
		var actual=land_roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		check(actual.size()==1,"one assembled Works for "+region)
		if actual.is_empty():continue
		var node=actual[0]
		var geom=node.has_meta("region_cache_geometry");var scatter=node.has_meta("region_cache_scatter")
		print("REGION_ADMISSION ",region," geometry=",geom," scatter=",scatter," location=",node.get_path())
		if geom or scatter:identified+=1
		check(geom==opt and scatter==opt,"explicit config parity "+region)
	check(admitted.size()==identified,"no other Works admitted")
	check(identified==(expected.size() if opt else 0),"only specified exact opt-in regions")
	var record=SAVE.create_slot("Regional cache QA")
	check(not record.is_empty(),"fresh named save")
	if not record.is_empty():check(SAVE.activate_slot(record.id),"fresh save active")
	var begin_play=Time.get_ticks_usec()
	await main._finish_title_adventure({"fresh":true,"devices":[-1,100],"host":false})
	await frames(3)
	print("REGION_FULL_PLAYING_US ",Time.get_ticks_usec()-begin_play)
	check(main.players.size()==2 and main.is_playing(),"actual fresh two-seat adventure")
	if main.players.size()!=2:quit(1);return
	var game=root.get_node("Game");var home=level.home;var fire=home.fire(level)
	check(home.indoors(main.player(1).pet.global_position) and home.indoors(main.player(2).pet.global_position),"both seats wake at actual home")
	check(game.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()) and game.checkpoint_for(2).is_equal_approx(fire.checkpoint_position()),"both registered home checkpoint positions")
	check(game.checkpoint_spawn_for(1).distance_to(game.checkpoint_spawn_for(2))>1.0,"distinct seat safe pads")
	var space=level.get_world_3d().direct_space_state
	for at in [Vector2(0,20),Vector2(0,30),Vector2(0,42)]:probe(space,LANTERN,at,"Lantern "+str(at))
	for at in [Vector2(-84.4,-65),Vector2(-84.4,-70),Vector2(-84.4,-74)]:probe(space,JADE,at,"Jade "+str(at))
	for at in [Vector2(-150,-80),Vector2(-150,-95),Vector2(-153,-110)]:probe(space,BOG,at,"Bog "+str(at))
	var water=LANTERN.water_y(Vector2(31,5));print("REGION_WATER_Y ",water)
	check(is_finite(water) and LANTERN._land.rivers.size()==3 and JADE._land.rivers.size()==1 and BOG._land.lakes.size()==1,"actual live river/lake topology")
	var honey_point=Vector3(-193,BOG.HONEY-0.1,-94)
	var honey=load("res://scripts/liquid/liquid.gd").under(honey_point)
	print("REGION_HONEY_UNDER ",honey_point," result=",honey)
	check(not honey.is_empty() and honey[0]=="honey" and is_equal_approx(float(honey[1]),BOG.HONEY),"actual live honey lake registration")
	var net=level.passenger_network
	check(is_instance_valid(net) and net.ferries.size()==2 and net.saddles.size()==4 and net.landings.size()==4,"actual two-ferry/four-port network registered")
	for ferry in net.ferries:
		check(ferry.is_inside_tree() and ferry.main==main and ferry.is_physics_processing(),"actual ferry activated "+ferry.name)
		for i in 4:
			check(ferry.dock_saddle(i).is_finite() and ferry.dock_landing(i).is_finite(),"finite actual ferry landing "+str(i))
	for name_ in ["CloudDock","CloudIslandHarbor"]:
		var nodes=level.find_children(name_,"Node3D",true,false)
		var found=nodes.filter(func(n):return n.has_method("_queue_live_sounds"))
		check(found.size()==1 and found[0].has_meta("live_sounds_started"),"actual attached dock sound registration "+name_)
	print("REGION FULL MAIN QA ",checks-bad,"/",checks," optin=",opt)
	quit(0 if bad==0 else 1)

