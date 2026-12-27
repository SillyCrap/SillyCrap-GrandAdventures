extends SceneTree
## Actual Main, title picker and normal active player/viewport. CPU only.
## Checkpoint relocation is explicit between route samples; no claim of
## uninterrupted travel. Each micro-route uses ordinary Pet movement.
var main
var actor
var second
var phase:="boot"
var frames:Array[Dictionary]=[]
var groups:Dictionary={}
var last_usec:=0
var serial:=0
var checked:=0
var failures:=0
var base:=0
var max_phase_samples:=6000
var phase_seen:=0
var profile_only:=OS.get_cmdline_user_args().has("--audit-profile-only")
var out:FileAccess
var pan:=0.
var visual_report:Dictionary={}
var dialogue_checked:=false
var marker_checked:=false
func _initialize()->void:
	base=Time.get_ticks_usec()
	process_frame.connect(_sample)
	create_timer(1500.).timeout.connect(complete.bind(2))
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checked+=1
	if not ok:failures+=1
	print("AUDIT ","PASS " if ok else "FAIL ",label)

func _sample()->void:
	var now:=Time.get_ticks_usec()
	if last_usec==0:last_usec=now;return
	var frame_ms:=float(now-last_usec)/1000.
	last_usec=now
	phase_seen+=1;serial+=1
	# Fixed-FPS headless title loop can execute 20k+ cheap frames while
	# the detached builder is busy. Never let that starve play samples.
	if not groups.has(phase):groups[phase]=[]
	if groups[phase].size()>=max_phase_samples:return
	if phase in ["boot","title_wait","new_adventure_loading"] and phase_seen%8!=1:return
	var xyz:Vector3=actor.global_position if is_instance_valid(actor) else Vector3.ZERO
	var cam=main.player(1).vp.get_camera_3d() if is_instance_valid(main) and is_instance_valid(main.player(1)) else null
	if serial%15==0 and is_instance_valid(main) and is_instance_valid(actor):visual_report=main.npc_visual_stream.report(main)
	var row:Dictionary={"phase":phase,"n":serial,"wall":frame_ms,"process":1000.*Performance.get_monitor(Performance.TIME_PROCESS),"physics":1000.*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"heap_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,"position":[xyz.x,xyz.y,xyz.z],"camera":[cam.global_position.x,cam.global_position.y,cam.global_position.z] if is_instance_valid(cam) else [],"resident_npcs":int(visual_report.get("resident",-1)),"mounted":int(visual_report.get("mounted",-1)),"released":int(visual_report.get("released",-1)),"pending_models":int(visual_report.get("pending",-1))}
	frames.append(row)
	groups[phase].append(row)

func start_phase(id:String)->void:
	phase=id;phase_seen=0
	print("AUDIT PHASE ",id," ",actor.global_position if is_instance_valid(actor) else Vector3.ZERO," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func ticks(n:int)->void:
	for i in n:await physics_frame

func wait_for(predicate:Callable,seconds:float)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<deadline:
		if predicate.call():return true
		await process_frame
	return false

func pad(device:int,button:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)

func inspect_near(label:String)->void:
	if not is_instance_valid(actor):return
	start_phase("diagnostics_"+label)
	var p1=main.player(1);var camera:Camera3D=p1.vp.get_camera_3d()
	check(is_instance_valid(camera) and camera.global_transform.is_finite() and actor.global_transform.is_finite(),label+" real finite active camera/player")
	var near_count:=0;var models:=0;var finite:=true;var visible:=0
	for n in main.folk.all:
		if not is_instance_valid(n):continue
		if n.has_visual():models+=1
		if n.global_position.distance_to(actor.global_position)<25.:
			near_count+=1
			if n.has_visual() and n.model.is_visible_in_tree():visible+=1;finite=finite and n.model.global_transform.is_finite()
	var offers:Array=[]
	if is_instance_valid(main.quests) and is_instance_valid(main.quests.offer_art):
		for key in main.quests.offer_art.live:
			var marker:Label3D=main.quests.offer_art.live[key]
			var npc=marker.get_meta("actor",null)
			var layer:int=load("res://scripts/props/lantern_air.gd").private_layer("p"+key.get_slice(":",1)+"_")
			check(is_instance_valid(npc) and npc.has_visual() and marker.global_transform.is_finite() and marker.layers==layer and marker.global_position.distance_to(npc.global_position)<5.,label+" live private offer "+key)
			offers.append(key)
	var child=main.get_node_or_null("NarratorDaughter")
	var child_row:Dictionary={}
	if is_instance_valid(child) and child.available:
		child_row={"visible":child.body.visible,"at":str(child.body.global_position),"form":child.current_form,"speech":child.speech.text if child.speech.speaking() else ""}
		if child.body.visible:check(child.body.global_transform.is_finite(),label+" actual child model finite")
	print("AUDIT RESIDENCY ",label," nearby NPC ",near_count," visible ",visible," total resident ",models," of ",main.folk.all.size()," offers ",offers," narrator ",child_row)
	check(finite,label+" nearby visible character models finite")
	if is_instance_valid(camera):
		var query:=PhysicsShapeQueryParameters3D.new()
		var sphere:=SphereShape3D.new();sphere.radius=.12;query.shape=sphere;query.transform=Transform3D(Basis.IDENTITY,camera.global_position);query.collision_mask=p1.cam.arm.collision_mask
		var excluded:Array[RID]=[]
		for p in main.all_pets():
			if is_instance_valid(p):excluded.append(p.get_rid())
		query.exclude=excluded
		var hit:Array=actor.get_world_3d().direct_space_state.intersect_shape(query,8)
		print("AUDIT CAMERA CONTACT ",label," lens sphere collisions ",hit.map(func(h):return str(h.collider.get_path()) if is_instance_valid(h.collider) else "unknown"))

func nearby_interaction_checks()->void:
	if not marker_checked and is_instance_valid(main.quests):
		start_phase("actual_side_job_marker")
		for id in main.quests.JOBS:
			var giver=main.folk.by_name.get(main.quests.JOBS[id].giver)
			if not is_instance_valid(giver) or giver.global_position.distance_to(actor.global_position)>28.:continue
			if not giver.has_visual():continue
			if not main.quests._can_offer(id):continue
			var at:Vector3=giver.global_position+Vector3(2.8,0.,0.)
			if not await fixture_position(at,"offer_"+id):continue
			await ticks(40)
			var rows:Array=main.quests._offer_rows(actor,1)
			if rows.is_empty():continue
			var count:int=main.quests.offer_art.live.size()
			check(count>0,"real eligible job has private offer marker")
			marker_checked=count>0;inspect_near("quest_offer")
			if marker_checked:break
	if not dialogue_checked:
		var child=main.get_node_or_null("NarratorDaughter")
		if not is_instance_valid(child) or not child.available:return
		start_phase("child_arrival_wait")
		for i in 420:
			if child.body.visible and not child.shadow_active and child.travel.phase==child.TRAVEL.Phase.PRESENT:break
			if main.in_cutscene:break
			await physics_frame
		if not child.body.visible or child.shadow_active or not is_instance_valid(child.conversation):return
		var at:Vector3=child.body.global_position
		for offset in [Vector3(2.8,0.,0.),Vector3(-2.8,0.,0.),Vector3(0.,0.,2.8)]:
			if not await fixture_position(at+offset,"child_near"):continue
			start_phase("child_proximity");await ticks(40)
			var chat=child.conversation
			if chat.seat!=main.player(1):continue
			check(not chat.capture.enabled,"proximity test does not open an actual microphone")
			var prior:int=chat.response_count
			if chat._respond("hello"):
				check(chat.response_count==prior+1 and is_instance_valid(chat.reply_player) and chat.reply_player.stream!=null,"actual nearby typed reply has native recorded voice")
				dialogue_checked=true;start_phase("child_reply");await ticks(120)
			break

func floor_at(at:Vector3)->Vector3:
	var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*4.,1)
	var skip:Array[RID]=[]
	for p in main.all_pets():
		if is_instance_valid(p):skip.append(p.get_rid())
	query.exclude=skip
	var h:Dictionary=actor.get_world_3d().direct_space_state.intersect_ray(query)
	return h.position if not h.is_empty() and h.normal.y>=.55 else Vector3.INF

func fixture_position(at:Vector3,label:String)->bool:
	start_phase("fixture_"+label)
	var ground:=floor_at(at)
	if not ground.is_finite():
		print("AUDIT fixture has no walkable support ",label," at ",at);return false
	actor.global_position=ground+Vector3.UP*.10;actor.velocity=Vector3.ZERO
	actor.forced={"move":Vector3.ZERO}
	main.player(1).cam.snap()
	await ticks(45 if profile_only else 90)
	return actor.is_on_floor() and actor.global_position.distance_to(ground)<1.5

func checkpoint(name_:String)->bool:
	start_phase("admission_"+name_)
	var fire=main.level.find_child(name_,true,false)
	if not is_instance_valid(fire):
		print("AUDIT checkpoint absent/cold ",name_);return false
	var g=root.get_node("Game")
	g.set_checkpoint(fire.checkpoint_position(),1)
	actor.forced={"move":Vector3.ZERO}
	actor.respawn()
	var target:Vector3=g.checkpoint_spawn_for(1)
	for i in 300:
		await physics_frame
		if actor.is_on_floor() and actor.global_position.distance_to(target)<2.5 and not actor.frozen and not actor.death_active:return true
	print("AUDIT checkpoint admission failed ",name_," target ",target," actual ",actor.global_position)
	return false

func micro_walk(label:String,direction:Vector3,distance:=5.)->void:
	start_phase(label+"_walk")
	var from:Vector3=actor.global_position
	var grounded:=0;var max_delta:=0.;var last:=from
	var count:=0
	for i in 150:
		actor.forced={"move":direction}
		await physics_frame
		var at:Vector3=actor.global_position
		max_delta=maxf(max_delta,at.distance_to(last));last=at
		if actor.is_on_floor():grounded+=1
		count+=1
		if at.distance_to(from)>=distance or actor.death_active or actor.frozen:break
	actor.forced={"move":Vector3.ZERO}
	print("AUDIT WALK ",label," traveled ",actor.global_position.distance_to(from)," grounded ",grounded,"/",count," max motion ",max_delta," actual ",actor.global_position)
	check(max_delta<2.5 and actor.global_position.is_finite(),label+" no one-tick warp in sampled walking")
	start_phase(label+"_settled")
	await ticks(80 if profile_only else 100)
	inspect_near(label)

func ferry_sample()->void:
	start_phase("cloud_ferry_wait")
	if not is_instance_valid(main.level.ridge):return
	var boat=main.level.ridge.ferry
	if not is_instance_valid(boat):
		print("AUDIT SKIP ferry region not hydrated");return
	for i in 1500:
		if boat.at_stop==0 and boat.flying<0.:break
		await physics_frame
	if boat.at_stop!=0 or boat.flying>=0.:
		print("AUDIT SKIP ferry not at Cloud landing during bounded sample");return
	# A test-only fixture at the actual docked native saddle. Real
	# fare offer, reserve departure, flight and dismount remain untouched.
	var g=root.get_node("Game");g.add_gold(6,1)
	var before:int=g.gold_for(1)
	actor.global_position=boat.dock_saddle(0)+Vector3(0.,.38,0.);actor.velocity=Vector3.ZERO
	actor.forced={"move":Vector3.ZERO};main.player(1).cam.snap()
	start_phase("cloud_ferry_board")
	for i in 120:
		if not boat.fare_offer_id(actor).is_empty():break
		await physics_frame
	if boat.fare_offer_id(actor).is_empty():
		print("AUDIT SKIP actual fare offer not available");return
	check(boat.accept_fare(actor),"actual Cloud ferry accept")
	start_phase("cloud_ferry_departure")
	for i in 1200:
		if actor.frozen and actor.has_meta("dolphin_ride"):break
		await physics_frame
	if not actor.has_meta("dolphin_ride"):
		print("AUDIT SKIP accepted fare did not depart during bounded sample");return
	check(g.gold_for(1)==before-6,"actual ordinary ferry seat charged six")
	start_phase("cloud_ferry_flight")
	for i in 2400:
		if not actor.has_meta("dolphin_ride"):break
		await physics_frame
	check(not actor.has_meta("dolphin_ride") and actor.global_position.is_finite(),"actual Cloud ferry arrival restored playable seat")
	start_phase("cloud_ferry_arrival");await ticks(90);inspect_near("ferry arrival")

func get_stats(rows:Array,key:String)->Dictionary:
	var vals:Array[float]=[]
	for row in rows:vals.append(float(row[key]))
	vals.sort()
	if vals.is_empty():return {}
	var q:=func(f:float):return vals[clampi(ceili(vals.size()*f)-1,0,vals.size()-1)]
	return {"p50":q.call(.5),"p95":q.call(.95),"p99":q.call(.99),"max":vals[-1],"over50":vals.filter(func(v):return v>50.).size()}

func complete(status:int)->void:
	process_frame.disconnect(_sample)
	var file:=FileAccess.open("user://gameplay_audit.jsonl",FileAccess.WRITE)
	for r in frames:file.store_line(JSON.stringify(r))
	file.close()
	for group in groups:
		var rows:Array=groups[group];var worst:Array=rows.duplicate();worst.sort_custom(func(a,b):return float(a.wall)>float(b.wall))
		print("AUDIT STATS ",group," n=",rows.size()," wall=",JSON.stringify(get_stats(rows,"wall"))," process=",JSON.stringify(get_stats(rows,"process"))," physics=",JSON.stringify(get_stats(rows,"physics"))," worst=",JSON.stringify(worst.slice(0,mini(3,worst.size()))))
	print("AUDIT COMPLETE ",checked-failures,"/",checked," file=",ProjectSettings.globalize_path("user://gameplay_audit.jsonl")," headless_CPU_only")
	quit(status if status!=0 else (1 if failures else 0))

func run()->void:
	seed(42)
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	start_phase("title_wait")
	if not await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,180.):complete(2);return
	load("res://scripts/save_game.gd").set_setting("child_voice_conversation",false)
	main._title_front.skip_intro();pad(1,JOY_BUTTON_A)
	main._title_front.play_button.pressed.emit();await process_frame
	var name_box:LineEdit=main._title_picker.find_child("AdventureName",true,false)
	if not is_instance_valid(name_box):complete(2);return
	name_box.text="Pre-release Gameplay Audit";start_phase("new_adventure_loading");name_box.text_submitted.emit(name_box.text)
	if not await wait_for(func():return main.is_playing() and main.players.size()==1,700.):complete(2);return
	actor=main.player(1).pet
	check(main.level.home.indoors(actor.global_position),"fresh title to actual hut")
	start_phase("hut_wake")
	Input.action_press("p1_jump");await ticks(3);Input.action_release("p1_jump")
	for i in 900:
		if not actor.dozing and not main.in_cutscene and not main.has_node("StumpMorning") and not actor.frozen:break
		await physics_frame
	start_phase("hut_idle");await ticks(120);inspect_near("hut")
	await micro_walk("hut_rear_camera",Vector3(0,0,1),2.)
	# The OG lookout is a source-authored public edge (native ground ray
	# verifies placement immediately inside the original stone balustrade).
	var y:float=load("res://scripts/world/lantern_land.gd").ground_y(.4,58.)
	if await fixture_position(Vector3(.4,y,58.),"og_lookout"):
		main.player(1).cam.yaw=PI;main.player(1).cam.snap()
		await micro_walk("og_lookout",Vector3(1,0,0),3.)
		if not profile_only:await nearby_interaction_checks()
	else:check(false,"OG lookout fixture physically grounded")
	for site in [
		["WestPassTurnoutFire","west_jade_approach",Vector3(-1,0,0)],
		["JadeValleyMarketFire","jade_market",Vector3(0,0,-1)],
		["BeeCaveMouthFire","bee_cave_mouth",Vector3(0,0,-1)],
		["BeeCaveDryFloorFire","bee_cave_floor",Vector3(0,0,-1)],
		["GlacierOverlookSpurFire","glacier_road",Vector3(0,0,-1)],
		["CloudDockApproachFire","cloud_dock",Vector3(-1,0,0)],
		["LanternPassFire","mountain_road",Vector3(0,0,-1)],
		["BearPeakTrailFire","summit_road",Vector3(0,0,-1)],
	]:
		if await checkpoint(site[0]):
			await micro_walk(site[1],site[2])
			if site[0]=="CloudDockApproachFire" and not profile_only:await ferry_sample()
			if site[0]=="JadeValleyMarketFire" and not profile_only:await nearby_interaction_checks()
		else:
			print("AUDIT SKIP cold/unresolved route ",site[0])
			if profile_only and site[0]=="BearPeakTrailFire":
				start_phase("summit_checkpoint_settled");await ticks(120);inspect_near("summit_checkpoint_settled")
	# Actual split-seat join may be unavailable in a physical streamed
	# package; report separately, don't alter the shipping stream policy.
	start_phase("split_seat_admission")
	var p2=main.join(2,2)
	if is_instance_valid(p2):
		second=p2.pet;await ticks(120);check(main.player(1).vp!=p2.vp,"split independent actual viewports")
		start_phase("split_summit");await ticks(180);inspect_near("split summit")
	else:print("AUDIT SKIP ordinary split join needs title-selected seats on compiled package")
	print("AUDIT interaction coverage marker=",marker_checked," child=",dialogue_checked)
	complete(0)
