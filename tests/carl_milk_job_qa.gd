extends SceneTree
var count:=0
var fail:=0
func _initialize():run.call_deferred()
func need(ok:bool,label:String)->bool:
	print("MILK JOB ","PASS " if ok else "FAIL ",label)
	if ok:count+=1
	else:fail+=1
	return ok
func press(q,p,at:Vector3)->void:
	p.global_position=at;p.velocity=Vector3.ZERO
	p.power_t+=1.;p.last_interact_t=p.power_t
	q._process(.65)
func floor_point(game,uv:Vector2,approach_y:float=-INF)->Vector3:
	var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
	var y:float=game.level.terrain.ground_y(uv.x,uv.y)
	var high:=maxf(y+2.,approach_y+2.)
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(uv.x,high,uv.y),Vector3(uv.x,y-2.,uv.y),1))
	return hit.position+Vector3.UP*.08 if not hit.is_empty() else Vector3.INF
func walk(p:CharacterBody3D,dest:Vector3)->bool:
	for i in 450:
		var d:=dest-p.global_position;d.y=0.
		if d.length()<.6 and absf(p.global_position.y-dest.y)<1.0:
			p.forced={"move":Vector3.ZERO};return true
		p.forced={"move":d.normalized(),"action":false,"sprint":false}
		await physics_frame
	return false
func run():
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true;root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 1000:
		if game.player(1)!=null and game.is_playing() and not game.in_cutscene and not game.player(1).pet.frozen:break
		await physics_frame
	var q=game.quests;q.set_process(false)
	var p=game.player(2).pet;var p1=game.player(1).pet
	var giver=game.folk.by_name.get("Auntie Clover")
	var carl=game.folk.by_name.get("Carl")
	if not need(is_instance_valid(giver) and is_instance_valid(carl),"real dairy farmer and milk stall owner"):quit(1);return
	for i in 20:
		if q.schedule.offer("Auntie Clover",true,true)=="carl_milk_run":break
		for j in 300:q.schedule.advance(1.,true,true)
	print("MILK OFFER ",q.schedule.offer("Auntie Clover",true,true)," seat ",game.player(2).slot," controlled ",p.controlled," giver ",giver.hidden_for_player)
	press(q,p,giver.global_position+Vector3(.8,0,0))
	if not need(q.state.get("carl_milk_run")=="on" and q.carrier_seat.get("carl_milk_run")==2 and q.props["carl_milk_run"].get_parent()==p.model_root,"physical P2 interaction accepts sealed local dairy pail"):quit(1);return
	var target=q.milk_target(2)
	if not need(is_instance_valid(target) and q.milk_target(1)==null,"seat-private actual milk counter objective"):quit(1);return
	var before:int=root.get_node("Game").gold_for(2)
	var at:Vector3=target.global_position
	press(q,p1,at)
	need(root.get_node("Game").gold_for(2)==before and q.state.get("carl_milk_run")=="on","other seat cannot deliver or collect")
	p1.global_position=Vector3(0,0,3);p1.velocity=Vector3.ZERO
	# Traverse the actual dairy's approach and the public crossing to the milk counter.
	# The physical route may be adjusted if the direct surveyed approach is blocked.
	var points:=[Vector2(54.6,30.),Vector2(47.4,27.4),Vector2(40.2,26.6),Vector2(34.2,26.4),Vector2(26.,26.6),Vector2(18.,27.2),Vector2(11.,26.8),Vector2(5.,27.),Vector2(at.x,at.z)]
	var start:=floor_point(game,points[0])
	if not start.is_finite():quit(4);return
	p.global_position=start;p.velocity=Vector3.ZERO
	var walked:=true
	for uv:Vector2 in points:
		var goal:=floor_point(game,uv,p.global_position.y)
		print("MILK ROUTE ",uv," from ",p.global_position," to ",goal)
		if not goal.is_finite() or not await walk(p,goal):
			print("MILK WALK STALL ",p.global_position," goal ",goal)
			walked=false;break
	need(walked,"actual P2 walks from farm approach to existing milk stall")
	if not walked:quit(5);return
	var pos:Vector3=p.global_position
	press(q,p,pos)
	need(q.state.get("carl_milk_run")=="done" and root.get_node("Game").gold_for(2)==before+2 and not q.props.has("carl_milk_run"),"delivery pays exactly two gold to assigned seat")
	press(q,p,pos)
	need(root.get_node("Game").gold_for(2)==before+2,"repeated input never pays again")
	var save=load("res://scripts/save_game.gd")
	need(save.save(game),"save completed delivery")
	q.restore(JSON.parse_string(FileAccess.get_file_as_string("user://save.json")).side_jobs)
	need(q.state.get("carl_milk_run")=="done" and q.milk_target(2)==null,"completed save restores no objective")
	print("MILK JOB QA ",count,"/",count+fail)
	game.queue_free();await process_frame;quit(1 if fail else 0)
