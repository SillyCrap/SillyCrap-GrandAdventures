extends SceneTree
const ID:="kids_hide_seek"
var checks:=0
var fails:=0
func _initialize():
	create_timer(500.).timeout.connect(quit.bind(2))
	run.call_deferred()
func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:fails+=1
	print("HIDE SEEK ","PASS " if ok else "FAIL ",what)
	return ok
func frames(n:int):
	for i in n:await physics_frame
func press(q,p):
	p.forced={"move":Vector3.ZERO,"interact":true}
	await frames(3);q._process(.05);await frames(4)
func at(p,spot:Vector3):
	p.global_position=spot+Vector3.UP*.1;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
	await frames(8)
func walk(p,target:Vector3,near:=.50)->bool:
	for i in 500:
		var to:Vector3=(target-p.global_position).slide(Vector3.UP)
		if to.length()<near and absf(target.y-p.global_position.y)<.85:
			p.forced={"move":Vector3.ZERO};return true
		p.forced={"move":to.normalized()*.8}
		await physics_frame
	print("HIDE WALK STUCK ",p.global_position," -> ",target," colliders ",range(p.get_slide_collision_count()).map(func(i):return str(p.get_slide_collision(i).get_collider().get_path())))
	return false
func run():
	var h=load("res://scripts/quest_hide_seek.gd")
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(1,0)
	for i in 900:
		if main.is_playing() and main.player(2)!=null and not main.player(2).pet.frozen:break
		await physics_frame
	var q=main.quests
	var p1=main.player(1).pet;var p2=main.player(2).pet
	var g=root.get_node("Game")
	g.restore_wallets({})
	var sm=main.level.town.snowman
	var tiny=main.folk.by_name["Tiny"]
	var kids:Array=[tiny,main.folk.by_name["Bean"],main.folk.by_name["Dot"]]
	var spots:Array=kids.map(func(k):return k.global_position)
	check(kids.all(func(k):return k.role=="ratkid" and k.extra.job=="snowman"),"three existing children, no duplicate actors")
	for s in range(1,101):
		q.schedule._seed=s
		if q.schedule.offer("Tiny",true,true)==ID:break
	check(q.schedule.offer("Tiny",true,true)==ID,"deterministic actual Tiny offer")
	# Real model and input at the snowman; P1 stays clear.
	await at(p1,Vector3(.5,sm.global_position.y,57.0))
	await at(p2,tiny.global_position+Vector3(1.45,0,0))
	for i in 3:kids[i].ensure_visual()
	print("HIDE BEFORE ",kids.map(func(k):return [k.char_name,k.global_position,k.global_position.distance_to(sm.global_position),k.extra.get("hide_seek_mode","")])," player ",p2.global_position," seat ",main.player(2).slot," offer ",q.schedule.offer("Tiny",true,true))
	for group in h.CANDIDATES:
		for candidate in group:
			var route=h._route(main,candidate,true)
			print("HIDE CANDIDATE ",candidate[0]," valid ",not route.is_empty())
	print("HIDE PREFLIGHT ",q._hide_offer_ready())
	await press(q,p2)
	if not check(q.state[ID]=="on" and q.carrier_seat[ID]==2 and q._hide_routes.size()==3,"actual P2 B accepts validated route layout"):quit(1);return
	print("HIDE ROUTES ",q._hide_routes)
	check(q.schedule.offer("Tiny",true,true)=="" and q.state["tiny_snowman"]!="on","snowman and hide-and-seek cannot overlap")
	var journal=load("res://scripts/pause_adventure.gd").snapshot(main,2)
	check(journal.jobs.any(func(j):return j.id==ID and "0/3" in j.detail),"journal shows progress without exact hiding spot")
	check(q.hide_target(2)==sm and q.hide_target(1)==null,"compass only points at search neighborhood")
	# Stay in the middle of the actual region so children remain physically
	# admitted and run the route themselves.
	await at(p1,Vector3(.5,0.2,39.0))
	for i in 2400:
		if i%15==0:q._hide_tick()
		if q._hide_ready:break
		await physics_frame
	for i in 3:print("HIDE CHILD ",kids[i].char_name," ",kids[i].global_position," mode ",kids[i].extra.get("hide_seek_mode","")," next ",kids[i].extra.get("hide_seek_path",[]))
	if not check(q._hide_ready and kids.all(func(k):return k.extra.get("hide_seek_mode")=="hidden"),"all three actual NPCs physically scamper to hiding places"):quit(1);return
	for i in 3:check(kids[i].global_position.distance_to(q._hide_routes[i][-1])<.8 and kids[i].global_position.distance_to(spots[i])>2.5,"child moved to real hidden point "+kids[i].char_name)
	var way:Array=q._hide_routes[0].duplicate()
	await at(p1,way[-1]+Vector3(0,0,.8));await press(q,p1)
	check(q.hide_mask==0 and g.gold_for(1)==0,"second seat can't claim another seat's find")
	await at(p1,Vector3(.5,0.2,39.0))
	# Search in reverse order, rather than requiring the three children to
	# be found in an arbitrary sequence. Walk into each physical alcove.
	for index in [2,0,1]:
		way=q._hide_routes[index].duplicate()
		if index==0 and absf(way[-1].x+6.5)<.1:
			var space=main.level.town.get_world_3d().direct_space_state
			way=[]
			for point in [Vector2(.5,52.5),Vector2(-3.5,52.5),Vector2(-3.5,49.5),Vector2(-4,49.5),Vector2(-4,46.5),Vector2(-6.5,46.5),Vector2(-6.5,48.5)]:
				way.append(h._floor(space,point))
		await at(p2,way[0])
		for point in way:
			if not check(await walk(p2,point,.95 if point==way[-1] else .25),"actual player walks to hiding route waypoint "+str(point)):quit(1);return
		await press(q,p2)
		check((q.hide_mask&(1<<index))!=0,"find "+kids[index].char_name+" through real B interaction")
		if index==2:
			await press(q,p2)
			check(h.count(q.hide_mask)==1 and g.gold_for(2)==0,"same child never counts twice; no early reward")
			var saver=load("res://scripts/save_game.gd")
			check(saver.save(main,"user://hide_seek_qa.json"),"persist active actual save")
			var saved=JSON.parse_string(FileAccess.get_file_as_string("user://hide_seek_qa.json"))
			var prior_layout:Array=q._hide_layout.duplicate()
			check(saved.side_jobs[ID].found_mask==4 and saved.side_jobs[ID].layout.map(func(v):return int(v))==prior_layout and saved.side_jobs._schedule.accepted[ID].phase==1,"serialized exact found child and phase")
			q.restore(saved.side_jobs);q._hide_tick()
			check(q.hide_mask==4 and q.carrier_seat[ID]==2 and q._hide_ready and q._hide_layout==prior_layout,"reloaded unfinished kids, does not reset progress")
			check(main.play_as(main.player(2),"Stiffles"),"switch Larry to Stiffles for the tight hiding places")
			p2=main.player(2).pet
			check(q._hide_pet()==p2 and q.hide_mask==4 and g.gold_for(2)==0,"same seat carries search progress through character switch")
	check(q.state[ID]=="done" and g.gold_for(2)==2 and g.gold_for(1)==0 and q.schedule.accepted(ID).is_empty(),"all three found grants exactly two gold once")
	await press(q,p2)
	check(g.gold_for(2)==2 and q.hide_target(2)==null,"repeat press never rewards and search objective clears")
	var saver=load("res://scripts/save_game.gd")
	check(saver.save(main,"user://hide_seek_qa.json"),"persist completed job")
	var saved=JSON.parse_string(FileAccess.get_file_as_string("user://hide_seek_qa.json"))
	q.restore(saved.side_jobs)
	check(q.state[ID]=="done" and kids.all(func(k):return not k.extra.has("hide_seek_mode") and k.extra.job=="snowman" and not k.extra.has("hide_seek_exceptions")),"reload completed restores original snowman/tag and removes scoped body exceptions")
	print("HIDE SEEK QA ",checks-fails,"/",checks)
	quit(1 if fails else 0)
