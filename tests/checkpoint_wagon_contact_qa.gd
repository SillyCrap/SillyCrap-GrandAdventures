extends SceneTree
## Production native Main, ordinary world, original shaft shuttle and physical
## kettle. No source-streaming data, fixture authority or game-rule overrides.
var failed:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String)->bool:
	checks+=1;failed+=int(not ok)
	print("WAGON CHECKPOINT ",("PASS " if ok else "FAIL "),msg)
	return ok
func frames(count:int):
	for i in count:await physics_frame
func run():
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	var end:=Time.get_ticks_msec()+300000
	while (main.pause==null or not main.is_processing()) and Time.get_ticks_msec()<end:await process_frame
	if not check(main.pause!=null and main.is_processing(),"ordinary native Main ready"):quit(1);return
	main.start(0,-1)
	await frames(45)
	var p=main.player(1).pet
	for i in 1800:
		if not p.dozing and not main.in_cutscene and not main.has_node("StumpMorning"):break
		await physics_frame
	if not check(not p.dozing and not main.in_cutscene,"original player awake and released"):quit(1);return
	var director=main.story.checkpoint_bear
	var fire=director._fire_for("honeyvein_lower")
	var cart=main.level.mine.line_hub.shuttles[0]
	if not check(is_instance_valid(fire) and is_instance_valid(cart) and not director.has_pending() and director.site.is_empty(),"native Mine rail and unearned original kettle available"):quit(1);return
	var state=root.get_node("Game")
	var prior:Vector3=state.checkpoint_for(1)
	var cheats=load("res://scripts/dev_cheats.gd").new();cheats.main=main;main.add_child(cheats)
	cheats._move(main.player(1),cart._cart.global_position+Vector3.UP*.81,Vector3.FORWARD)
	p.forced={"move":Vector3.ZERO}
	var trips:int=cart.trips
	var carried:=false;var false_proposal:=false;var overlap:=0;var queued:=0;var seen_wagon:=false
	for i in 3000:
		await physics_frame
		if p.fainted or p.death_active:break
		if cart.has_rider(p):carried=true
		if director.native_wagon_passenger(p):seen_wagon=true
		if fire.overlaps_body(p) and director.native_wagon_passenger(p):
			overlap+=1
			if fire._checkpoint_pending.has(p):queued+=1
		if director.has_pending() or not director.site.is_empty():false_proposal=true
		if carried and cart.trips>trips and not cart.is_traveling:break
	check(seen_wagon and overlap>0 and queued>0 and not false_proposal,"actual native wagon crosses original kettle, overlap queued without Bear proposal")
	check(not fire.overlaps_body(p) and not fire._checkpoint_pending.has(p),"leaving actual trigger cancels transit overlap")
	check(carried and cart.trips>trips and cart.current_stop==1 and p.is_on_floor() and cart.has_rider(p) and p.global_position.distance_to(cart._cart.global_position)<2.1,"native Line 1 rider retains original physical wagon custody")
	check(state.checkpoint_for(1).is_equal_approx(prior) and not fire.lit,"ride cannot save or ignite unearned kettle")
	# Explicit setup is not activation. A real foot approach must still work.
	var sites=load("res://scripts/upper_route_checkpoints.gd")
	var space=main.get_world_3d().direct_space_state
	var probe:Vector3=fire.global_position+Vector3.UP*.2
	var hit:Dictionary=sites._floor_at(space,probe,2.)
	if not hit.is_empty():probe=hit.position+Vector3.UP*.08
	cheats._move(main.player(1),probe,Vector3.FORWARD)
	p.forced={"move":Vector3.ZERO};p.velocity=Vector3.ZERO
	await frames(60)
	check(not director.has_pending() and director.site.is_empty(),"stationary setup at unearned kettle does not propose")
	var approach:=Vector3.INF
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3(-1,0,-1).normalized(),Vector3(1,0,1).normalized()]:
		var at:Vector3=fire.global_position+dir*4.2
		var h:Dictionary=sites._floor_at(space,at,2.)
		if h.is_empty() or h.normal.y<.85:continue
		if sites._standing_clear(space,h.position):
			approach=h.position+Vector3.UP*.08;break
	if not check(approach.is_finite(),"original safe Mine foot approach surveyed"):quit(1);return
	cheats._move(main.player(1),approach,Vector3.FORWARD)
	p.forced={"move":Vector3.ZERO};p.velocity=Vector3.ZERO
	await frames(45)
	for i in 220:
		p.forced={"move":(fire.global_position-p.global_position).slide(Vector3.UP).normalized()*.65}
		await physics_frame
		if director.has_pending():break
	p.forced={"move":Vector3.ZERO}
	check(director.pending.has("honeyvein_lower") and not director.receipts.has("honeyvein_lower"),"genuine on-foot approach after actual ride proposes original Mine Bear")
	for i in 220:
		if director.site=="honeyvein_lower" and director.landed:break
		await physics_frame
	check(director.site=="honeyvein_lower" and director.landed,"original public Bear still starts and physically lands")
	print("WAGON CHECKPOINT NATIVE ",checks-failed,"/",checks)
	quit(1 if failed else 0)
