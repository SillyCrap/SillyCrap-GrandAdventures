extends SceneTree
var main
var game
var p
var buddy
var cast
var director
var producer
var checks:=0
var failures:=0
var route=load("res://scripts/opening_chapter_route.gd")
func _initialize():
	create_timer(1200.).timeout.connect(quit.bind(2));run.call_deferred()
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1
	print("STORY LIVE ","PASS " if ok else "FAIL ",msg)
func frames(n:int)->void:
	for i in n:await physics_frame
func aim(at:Vector3,press:=false,held:=false)->void:
	var d:Vector3=(at-p.global_position).slide(Vector3.UP)
	p.forced={"move":d.normalized() if d.length()>.18 else Vector3.ZERO,"action":press,"action_held":held,"sprint":false}
func walk(at:Vector3,epsilon:=.7,max_frames:=1100)->bool:
	for i in max_frames:
		if Vector2(at.x-p.global_position.x,at.z-p.global_position.z).length()<=epsilon:
			aim(p.global_position);return true
		aim(at);await physics_frame
	aim(p.global_position)
	print("WALK BLOCK at ",p.global_position," expected ",at," buddy ",buddy.global_position," stage ",game.opening_chapter.stage())
	return false
func scene(name:String,next:String,skip:=false)->bool:
	# Let the autonomous buddy catch up without moving another local seat.
	p.forced={}
	print("WAIT SCENE ",name," p=",p.global_position," floor=",p.is_on_floor()," controlled=",p.controlled," frozen=",p.frozen," ready=",cast.ready_for_scene(name)," Queen=",cast._queen().global_position," Mayor=",cast._mayor().global_position)
	var started:=false
	var elapsed_frames:=0
	var cover_seen:=false
	var queen_plea:=false
	var daughter_voice:=false
	var saw_intro:=false
	var p2_ignored:=false
	for i in range(4200):
		await physics_frame
		elapsed_frames+=1
		if is_instance_valid(director.queen_cover):
			cover_seen=true
			if elapsed_frames==1:
				check(p.frozen,"immediate staging cover holds authentic hero")
				check(load("res://scripts/story/voice_scene_gate.gd").cinematic(main),"immediate staging mutes ambient narrator and mic")
		if i%300==0:
			print("WAIT ",name," i=",i," p=",p.global_position," floor=",p.is_on_floor()," ready=",cast.ready_for_scene(name)," owner=",game.opening_chapter._owner(main,game,true)," queen=",cast._queen().global_position," mayor=",cast._mayor().global_position," job=",cast._jobs," token=",director.token," forced=",p.forced," claim=",game.opening_chapter._claim)
		if director.token!=0 and is_instance_valid(director.camera):
			if not started:
				started=true
				check(elapsed_frames<=180,"actual cinematic begins within 3 seconds of final defeat: "+str(elapsed_frames))
				print("SCENE CAMERA ",name," p=",p.global_position," buddy=",buddy.global_position," companion=",director.scene_companions.size())
			if "I'm his daughter" in director.caption_line:saw_intro=true
			if director.caption_speaker=="Queen Bee" and director.scene_voice.last_key=="queen_native_buzz" and director.scene_voice.nonverbal_cues>0 and director.scene_voice.player.stream!=null:queen_plea=true
			if director.caption_speaker=="Narrator's daughter" and director.scene_voice.last_key.begins_with("daughter_") and director.scene_voice.player.stream!=null:daughter_voice=true
			if i%30==0 and not p2_ignored:
				Input.action_press("p2_interact");await physics_frame;Input.action_release("p2_interact")
				p2_ignored=director.token!=0
			if skip and director.time>3.0:
				Input.action_press("p1_interact");await physics_frame;Input.action_release("p1_interact")
		if game.opening_chapter.stage()==next:
			check(started,name+" real active P1 camera")
			if name=="meet_queen":
				check(saw_intro,"daughter introduction appeared in actual caption")
				check(cover_seen,"victory immediately cues short covered stage")
				check(queen_plea and daughter_voice,"actual Queen plea and daughter voice played")
			check(p2_ignored,name+" P2 input does not skip")
			check(not p.frozen and not buddy.has_meta("opening_companion_token"),name+" restored hero and companion")
			check(main.player(1).vp.get_camera_3d()==main.player(1).cam.cam,name+" actual gameplay camera restored")
			print("SCENE FRAME ",name," hero pair framed ",director.party_framed_beats.get(name,false)," count=",director.party_shot_count)
			check(director.party_framed_beats.get(name,false),name+" real both-hero composition")
			return true
	print("SCENE TIMEOUT ",name," stage=",game.opening_chapter.stage()," cast=",cast.blocker," camera=",director.camera," token=",director.token," failures=",director.failures)
	return false
func run()->void:
	main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing() or main.startup_world_pending():await process_frame
	cast=main.get_node("OpeningStoryCast"); director=main.get_node("OpeningCinematics");producer=main.get_node("OpeningStoryAmbush");game=root.get_node("Game")
	await main._finish_title_adventure({"fresh":true,"devices":[-1],"host":false})
	await frames(45)
	p=main.player(1).pet;buddy=main.larry
	Input.action_press("p1_jump");await frames(3);Input.action_release("p1_jump")
	for i in 900:
		if not p.dozing and not p.frozen:break
		await physics_frame
	check(game.opening_chapter.stage()=="initial_ambush","fresh actual chapter")
	# Fixture begins immediately outside surveyed boundary, not inside combat;
	# remaining route, combat and chapter changes are genuine player control.
	var a:=Vector3(-136.5,-31.55,-56.8)
	var b:=Vector3(-137.4,-31.55,-57.2)
	for actor in [p,buddy]:
		var at:Vector3=a if actor==p else b
		var ground:Dictionary=producer._surface_near(at)
		if ground.is_empty():
			print("No entry support ",at);quit(1);return
		actor.global_position=ground.position+Vector3.UP*.1;actor.velocity=Vector3.ZERO
	aim(p.global_position);await frames(90)
	check(p.is_on_floor(),"outside route grounded")
	var spawned:=false
	var prelude_seen:=false
	var prelude_voice:=false
	var prelude_exit:=false
	var held_pack:Array=[]
	for f in 3600:
		await physics_frame
		var pack:Array=producer.pack_for(route.AMBUSH_ID)
		var alive:Array=[]
		for actor in pack:
			if is_instance_valid(actor) and actor.life>0:alive.append(actor)
		if not alive.is_empty():spawned=true
		if director.beat=="precombat":
			p.forced={}
			if not prelude_seen:
				prelude_seen=true
				held_pack=alive.duplicate()
				check(alive.size()==3 and alive.all(func(a):return not a.is_physics_processing() and a.emerge_left>0. and a.collision_layer==0), "all actual spawned enemies remain genuinely buried/collision-disabled")
				check(director.camera_committed and p.frozen, "real precombat P1 private camera and owned freeze")
				Input.action_press("p2_interact");await physics_frame;Input.action_release("p2_interact")
				check(director.beat=="precombat","P2 cannot skip precombat")
			if director.scene_voice.last_key=="father_snow_discovery":prelude_voice=true
			continue
		if prelude_seen and not prelude_exit:
			prelude_exit=true
			check(prelude_voice,"original configured native narrator precombat line")
			check(not p.frozen and main.player(1).vp.get_camera_3d()==main.player(1).cam.cam,"natural precombat ends in actual controls")
			check(held_pack==alive and alive.all(func(a):return a.is_physics_processing()),"same actual enemies resume, no duplicate pack")

		if game.opening_chapter.stage()=="meet_queen":break
		if alive.is_empty():
			aim(Vector3(-128.,p.global_position.y,-56.8));continue
		alive.sort_custom(func(a,b):return a.global_position.distance_to(p.global_position)<b.global_position.distance_to(p.global_position))
		var enemy=alive[0]
		var delta:Vector3=(enemy.global_position-p.global_position).slide(Vector3.UP)
		var direction:=delta.normalized()
		if enemy.emerge_left>0 or p.rig.ragdolling:aim(p.global_position)
		elif p.winding:aim(enemy.global_position)
		elif p.charging>0. or p.butt>0. or p.glide>0.:aim(enemy.global_position)
		elif enemy.windup_until>0. and enemy.target==p and delta.length()<1.8 and p.facing.dot(direction)<.35:aim(p.global_position+direction.cross(Vector3.UP)*2.)
		elif delta.length()<2.25 and p.facing.dot(direction)>.45 and p.is_on_floor():aim(enemy.global_position,true,false)
		else:aim(enemy.global_position)
		if f%300==0:print("COMBAT ",f," stage=",game.opening_chapter.stage()," pos=",p.global_position," alive=",alive.map(func(a):return a.life))
	check(prelude_seen and prelude_exit,"actual fresh-game continuous entry triggers precombat")
	check(spawned,"actual entry spawned authored snow pack")
	check(game.opening_chapter.stage()=="meet_queen","actual player headbutt defeats opening pack")
	if game.opening_chapter.stage()!="meet_queen":quit(1);return
	check(route.queen_gate(p.global_position),"real grounded player is already at the Jade entrance after battle")
	check(not cast._queen().visible,"real Queen hidden through combat; no visible relocation")
	var cleared_at:Vector3=p.global_position
	# Stop movement exactly where the real fight completed. Queen must
	# approach this location instead of asking P1 to walk to the market.
	if not await scene("meet_queen","meet_mayor"):quit(1);return
	check(p.global_position.distance_to(cleared_at)<2.,"Queen camera starts at the gate without player travel to the market")
	check(not route.near(p.global_position,route.MARKET_WAYPOINT,10.,3.),"old market anchor is not required")
	check(game.opening_chapter.save_state().stage=="meet_mayor","one-time Queen completion is saved")
	print("IMMEDIATE QUEEN QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
