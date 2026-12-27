extends SceneTree
## Isolated Windows actual Main GPU + CPU benchmark; avoid modifying production scripts.
## Checkpoint relocation is explicit between route samples; no claim of
## uninterrupted travel. Each micro-route uses ordinary Pet movement.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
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
var measured_viewports: Dictionary={}
var measured_frame := -1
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
	if is_instance_valid(actor):
		row.merge(_render_sample())
	else:
		row.merge({"render_cpu_ms":0.,"render_gpu_ms":0.,"render_setup_cpu_ms":0.,"render_viewports":[]})
	frames.append(row)
	groups[phase].append(row)

func _render_sample()->Dictionary:
	var views:Array[Viewport]=[root]
	if is_instance_valid(main):
		for seat in main.players:
			if is_instance_valid(seat.vp) and seat.vp.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
				views.append(seat.vp)
	var setup:=RenderingServer.get_frame_setup_time_cpu()
	var cpu:=setup
	var gpu:=0.
	var view_rows:Array=[]
	for vp in views:
		var rid:=vp.get_viewport_rid()
		if not measured_viewports.has(rid):
			RenderingServer.viewport_set_measure_render_time(rid,true)
			measured_viewports[rid]=true
		var c:=RenderingServer.viewport_get_measured_render_time_cpu(rid)
		var g:=RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu+=c
		gpu+=g
		var counts:Dictionary={}
		for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_TYPE_CANVAS]:
			counts[str(kind)]={"objects":vp.get_render_info(kind,Viewport.RENDER_INFO_OBJECTS_IN_FRAME),"primitives":vp.get_render_info(kind,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),"draws":vp.get_render_info(kind,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)}
		view_rows.append({"name":str(vp.name),"cpu_ms":c,"gpu_ms":g,"passes":counts})
	var row:Dictionary={"render_cpu_ms":cpu,"render_gpu_ms":gpu,"render_setup_cpu_ms":setup,"render_viewports":view_rows,
		"objects":int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vram_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.}
	return row

func start_phase(id:String)->void:
	if groups.has(phase) and not groups[phase].is_empty():
		print("PROFILE_PHASE_COMPLETE ",phase," ",JSON.stringify(groups[phase][-1]))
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
	var file:=FileAccess.open("user://desktop_a11_physical_windows_digest_retake.jsonl",FileAccess.WRITE)
	for r in frames:file.store_line(JSON.stringify(r))
	file.close()
	for group in groups:
		var rows:Array=groups[group];var worst:Array=rows.duplicate();worst.sort_custom(func(a,b):return float(a.wall)>float(b.wall))
		print("AUDIT STATS ",group," n=",rows.size()," wall=",JSON.stringify(get_stats(rows,"wall"))," process=",JSON.stringify(get_stats(rows,"process")) ," physics=",JSON.stringify(get_stats(rows,"physics"))," render_cpu=",JSON.stringify(get_stats(rows,"render_cpu_ms"))," render_gpu=",JSON.stringify(get_stats(rows,"render_gpu_ms")))
	print("AUDIT COMPLETE ",checked-failures,"/",checked," file=",ProjectSettings.globalize_path("user://desktop_a11_physical_windows_digest_retake.jsonl")," real_renderer=",RenderingServer.get_current_rendering_method())
	quit(status if status!=0 else (1 if failures else 0))

func run()->void:
	seed(42)
	main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=false
	main.world_stream_candidate=config()
	root.add_child(main);current_scene=main
	start_phase("title_wait")
	if not await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,180.):complete(2);return
	load("res://scripts/save_game.gd").set_setting("child_voice_conversation",false)
	main._title_front.skip_intro();pad(1,JOY_BUTTON_A)
	main._title_front.play_button.pressed.emit();await process_frame
	var name_box:LineEdit=main._title_picker.find_child("AdventureName",true,false)
	if not is_instance_valid(name_box):complete(2);return
	name_box.text="Native Physical Terrain Windows Digest Retake";start_phase("new_adventure_loading");name_box.text_submitted.emit(name_box.text)
	if not await wait_for(func():return main.is_playing() and main.players.size()==1,700.):complete(2);return
	actor=main.player(1).pet
	if not is_instance_valid(main.world_stream_host) or not main.level.get_meta("actual_stream_configured",false):
		printerr("SOURCE STREAM actual provider did not mount; refusing fallback benchmark");complete(6);return
	var host=main.world_stream_host
	if host.runtimes.size()!=2:printerr("SOURCE STREAM not two original providers");complete(6);return
	print("SOURCE STREAM actual initial lower=",host.runtimes[0].initial_keys().size(),"/",host.runtimes[0].ids().size()," high=",host.runtimes[1].initial_keys().size(),"/",host.runtimes[1].ids().size()," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("DESKTOP GPU PROFILE ",RenderingServer.get_current_rendering_method()," ",RenderingServer.get_current_rendering_driver_name()," device=",RenderingServer.get_video_adapter_name()," root=",root.size," p1=",main.player(1).vp.size," scaling=",main.player(1).vp.scaling_3d_scale," user=",OS.get_user_data_dir())
	check(main.level.home.indoors(actor.global_position),"fresh title to actual hut")
	start_phase("hut_wake")
	Input.action_press("p1_jump");await ticks(3);Input.action_release("p1_jump")
	for i in 900:
		if not actor.dozing and not main.in_cutscene and not main.has_node("StumpMorning") and not actor.frozen:break
		await physics_frame
	start_phase("hut_idle");await ticks(120);inspect_near("hut")
	if is_instance_valid(main.sun):
		var prior:bool=main.sun.shadow_enabled
		main.sun.shadow_enabled=false
		await ticks(30)
		start_phase("diagnostic_hut_sun_shadow_off");await ticks(180)
		main.sun.shadow_enabled=prior
		await ticks(30)
		start_phase("diagnostic_hut_sun_shadow_restored");await ticks(180)
	await micro_walk("hut_rear_camera",Vector3(0,0,1),2.)
	for site in [
		["WestPassTurnoutFire","west_jade_approach",Vector3(-1,0,0)],
		["JadeValleyMarketFire","jade_market",Vector3(0,0,-1)],
		["GlacierOverlookSpurFire","glacier_road",Vector3(0,0,-1)],
	]:
		if await checkpoint(site[0]):
			await micro_walk(site[1],site[2])
			if site[0]=="CloudDockApproachFire" and not profile_only:await ferry_sample()
			if site[0]=="JadeValleyMarketFire" and not profile_only:await nearby_interaction_checks()
		else:
			print("AUDIT SKIP cold/unresolved route ",site[0])
			if profile_only and site[0]=="BearPeakTrailFire":
				start_phase("summit_checkpoint_settled");await ticks(120);inspect_near("summit_checkpoint_settled")
	print("SOURCE STREAM actual final lower=",host.runtimes[0].ids().size()-host.runtimes[0]._far.size(),"/",host.runtimes[0].ids().size()," high=",host.runtimes[1].ids().size()-host.runtimes[1]._far.size(),"/",host.runtimes[1].ids().size()," actual native actor guard checks=",host.checks," waits=",host.waits)
	print("AUDIT interaction coverage marker=",marker_checked," child=",dialogue_checked)
	complete(0)

func config()->Dictionary:
	var low=ResourceLoader.load("user://lower-actual-authoring.draft.res")
	var high=ResourceLoader.load("user://high-actual-authoring.draft.res")
	var ppath:="user://high-prepared-audit.prepared-draft.res"
	var prepared=ResourceLoader.load(ppath)
	var out:={"prepared_path":ppath}
	for name in ["lower","high"]:
		var d=low if name=="lower" else high
		var plan:Dictionary=d.get_meta("plan").duplicate(true)
		var survey:Dictionary=d.get_meta("survey")
		var pins:Array=[]
		for bucket in ["continue","transport"]:
			for p in plan.required[bucket]:
				pins.append({"reason":"actual native "+bucket+" registration","at":p,"requires_here":true,"registration_only":true})
		var seats:Array=[]
		for i in 2:seats.append({"slot":i+1,"at":survey.unassigned.spawn[i],"requires_here":false})
		plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true
		plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
		if name=="high":plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint;plan.source_sha=FileAccess.get_sha256(ppath)
		out[name+"_plan"]=plan
		out[name+"_active"]={"schema":1,"host_verified":true,"seats":seats,"pins":pins,"cameras":[]}
	return out

