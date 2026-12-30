extends SceneTree
## Two genuine resident Main/Pet/NetCoop instances, actual ENet, real
## native portals and host physics. Test-only relocations start on proven
## exterior route/pad support; no direct room pickup, guard kill or wallet.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const SURFACE:=preload("res://scripts/dungeons/dungeon_surface_owner.gd")
var main
var net
var role:String
var dir:String
var pass_count:=0
var fail_count:=0
var JUI
var disconnect_only:=false
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
	pass_count+=int(ok);fail_count+=int(not ok);print("DUNGEON LAN ",role," ", "PASS " if ok else "FAIL ",label)
	return ok
func frames(n:int)->void:
	for i in n:await physics_frame
func wait_for(pred:Callable,seconds:=100.)->bool:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while not pred.call() and Time.get_ticks_msec()<until:await process_frame
	return pred.call()
func mark(name_:String,value:Variant=true)->void:
	var path:=dir.path_join(name_)
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE);f.store_string(var_to_str(value));f.close()
	DirAccess.rename_absolute(path+".tmp",path)
func exists(name_:String)->bool:return FileAccess.file_exists(dir.path_join(name_))
func read(name_:String)->Variant:return str_to_var(FileAccess.get_file_as_string(dir.path_join(name_)))
func end(code:int)->void:
	print("DUNGEON LAN ",role," RESULT ",pass_count,"/",pass_count+fail_count)
	if role=="host":mark("host_done")
	else:mark("guest_done")
	if is_instance_valid(main):main.queue_free()
	await process_frame;quit(code if code else int(fail_count>0))
func mem(label:String)->void:
	var rss:=0;var hwm:=0
	if OS.get_name()=="Linux":
		var status:Array=[]
		if OS.execute("cat",["/proc/%d/status"%OS.get_process_id()],status)==0 and not status.is_empty():
			for line:String in str(status[0]).split("\n"):
				var words:=line.replace("\t"," ").split(" ",false)
				if words.size()>1 and words[0]=="VmRSS:":rss=int(words[1])
				if words.size()>1 and words[0]=="VmHWM:":hwm=int(words[1])
	var sites:=0;var visitors:=0;var room_roots:=0;var replica_gates:=0;var actor_leases:=0
	if is_instance_valid(main):
		var campaign=main.dungeon_campaign
		if is_instance_valid(campaign):
			sites=campaign.sites.size()
			for seat in range(1,6):visitors+=int(main.dungeon_has_visit(seat))
		if is_instance_valid(net):
			replica_gates=net.dungeon_wire.surface_owner.gates.size() if is_instance_valid(net.dungeon_wire.surface_owner) else 0
			actor_leases=net.dungeon_wire.actors.size()
		for top:Node in main.get_children():
			if top.scene_file_path in CATALOG.IDS.map(func(id):return CATALOG.approved_site(id).interior_scene):room_roots+=1
			if str(top.name).begins_with("DungeonSurfaceOwner") or str(top.name).begins_with("DungeonGuestSurfaceOwner"):
				for child:Node in top.get_children():
					if child.scene_file_path in CATALOG.IDS.map(func(id):return CATALOG.approved_site(id).interior_scene):room_roots+=1
	print("DUNGEON LAN MEM ",role," ",label," rss_kib=",rss," hwm_kib=",hwm," nodes=",int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))," objects=",int(Performance.get_monitor(Performance.OBJECT_COUNT))," resources=",int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))," host_sites=",sites," visits=",visitors," authored_room_roots=",room_roots," replica_gates=",replica_gates," guest_actor_leases=",actor_leases)

func finish_guest_disconnect()->void:
	var wire=net.dungeon_wire
	net.stop()
	check(wire.token==0 and not is_instance_valid(wire.room),"disconnect clears guest native room and visual lease")
	mem("immediate_disconnect_reset")
	mark("guest_done")
	print("DUNGEON LAN ",role," RESULT ",pass_count,"/",pass_count+fail_count)
	# Real stop queued a fresh scene; quit before rebuilding a third world.
	quit(int(fail_count>0))

func vec(x:Variant)->Vector3:
	var a:=str(x).trim_prefix("(").trim_suffix(")").split(",")
	return Vector3(float(a[0]),float(a[1]),float(a[2]))
func ramp_goal(gate:Node3D,id:String)->Vector3:
	return gate.to_global(Vector3(0,0,1.78 if id in ["dragon_kings_vault","weaver_maidens_loom"] else 1.45))
func release_move()->void:
	for a:String in ["p1_left","p1_right","p1_up","p1_down"]:Input.action_release(a)
func steer(to:Vector3)->void:
	var p=main.player(1).pet
	var yaw:float=main.player(1).cam.yaw
	var forward:=Vector3(-sin(yaw),0,-cos(yaw))
	var right:=Vector3(cos(yaw),0,-sin(yaw))
	var delta:Vector3=(to-p.global_position).slide(Vector3.UP)
	var d:=delta.length()
	var move:=delta.normalized()*clampf(d*.65,.27,1.)
	var x:=move.dot(right);var z:=move.dot(forward)
	for item:Array in [["p1_left",maxf(-x,0.)],["p1_right",maxf(x,0.)],["p1_up",maxf(z,0.)],["p1_down",maxf(-z,0.)]]:
		if float(item[1])>.01:Input.action_press(item[0],float(item[1]))
		else:Input.action_release(item[0])
func guest_walk(at:Vector3,tol:=.13,seconds:=35.)->bool:
	var until:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		var p=main.player(1).pet
		if (p.global_position-at).slide(Vector3.UP).length()<tol:release_move();await frames(7);return true
		steer(at)
		await physics_frame
	release_move();return false
func tap()->void:
	Input.action_press("p1_interact")
	for i in 6:await process_frame
	Input.action_release("p1_interact")
	await frames(8)

func local_walk(p:CharacterBody3D,points:Array,tol:=.13)->bool:
	for dst:Vector3 in points:
		var stale:=0;var best:=INF
		for f in 650:
			await physics_frame
			var course:Vector3=(dst-p.global_position).slide(Vector3.UP)
			if course.length()<tol and p.is_on_floor():p.forced={"move":Vector3.ZERO};break
			p.forced={"move":course.normalized()*clampf(course.length()*.65,.22,1.)}
			if course.length()<best-.015:best=course.length();stale=0
			else:stale+=1
			if stale>120 or f==649:
				print("LOCAL BLOCK ",dst," at ",p.global_position);p.forced={"move":Vector3.ZERO};return false
	p.forced={"move":Vector3.ZERO};await frames(4);return true

func room_points(room:Node3D,points:Array)->Array:
	var out:Array=[]
	for at:Vector3 in points:out.append(room.to_global(at))
	return out

func local_tap(p:CharacterBody3D)->void:
	p.forced={};await tap()

func turn(room:Node3D,p:CharacterBody3D,index:int,times:int,at:Vector3)->bool:
	if not await local_walk(p,room_points(room,[at]),.12):return false
	for i in times:
		var old:int=room._angles[index]
		await local_tap(p)
		if room._angles[index]!=(old+1)%4:return false
	return true

func fight(room:Node3D,p:CharacterBody3D,encounter:Node3D)->bool:
	var flank_steps:Array[Vector3]=[]
	var last_guard_id:=0
	for f in 2400:
		if not main.dungeon_has_visit(1) or encounter.complete:break
		var target;var dist:=INF
		for actor in encounter.actors.values():
			if not is_instance_valid(actor) or actor.life<=0 or actor.emerge_left>0.:continue
			var d:float=actor.global_position.distance_to(p.global_position)
			if d<dist:dist=d;target=actor
		if not is_instance_valid(target):p.forced={"move":Vector3.ZERO}
		else:
			var local:Vector3=room.to_local(p.global_position);var enemy_local:Vector3=room.to_local(target.global_position)
			if target.get_instance_id()!=last_guard_id:
				last_guard_id=target.get_instance_id();flank_steps.clear()
				if local.x*enemy_local.x<0. and absf(local.x)>.8:
					var side:=signf(local.x);flank_steps=[Vector3(side*2.3,0,local.z),Vector3(side*2.3,0,20.7),Vector3(-side*3.0,0,20.7)]
			if not flank_steps.is_empty():
				var step:Vector3=room.to_global(flank_steps[0]);var course:Vector3=(step-p.global_position).slide(Vector3.UP)
				if course.length()<.24:flank_steps.pop_front()
				else:
					p.forced={"move":course.normalized()*clampf(course.length()*.7,.22,1.)};await physics_frame;continue
			var delta:Vector3=(target.global_position-p.global_position).slide(Vector3.UP);var aim:=delta.normalized();var phase:=f%32;var near:=delta.length()<2.45;var move:=aim
			if target.windup_until>target.clock and delta.length()<2.0 and not p.winding and p.butt<=0.:
				var tangent:=Vector3(aim.z,0,-aim.x);var try_local:=room.to_local(p.global_position+tangent*1.2)
				move=tangent if absf(try_local.x)<9.0 and try_local.z>20.1 and try_local.z<27.8 else -tangent
			p.forced={"move":move,"action":phase==0 and near,"action_held":phase<4 and near}
		await physics_frame
		if f%120==0:print("LAN ACTUAL GUARD ",f," ",encounter.status()," at ",room.to_local(p.global_position))
	p.forced={"move":Vector3.ZERO}
	return main.dungeon_has_visit(1) and encounter.complete

func guest_points(points:Array,tol:=.2)->bool:
	for at:Vector3 in points:
		if not await guest_walk(at,tol,50.):return false
	return true

func setup()->void:
	JUI=load("res://scripts/jui_conversion_runtime.gd")
	var game=root.get_node("Game");game.reset()
	main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main;await process_frame
	main.start(0)
	await frames(25)
	net=main.net

func run()->void:
	role=OS.get_environment("DUNGEON_LAN_ROLE");dir=OS.get_environment("DUNGEON_LAN_SYNC")
	disconnect_only=OS.get_environment("DUNGEON_LAN_DISCONNECT_ONLY")=="1"
	await setup()
	if not check(main.is_playing() and not main.world_stream_decision.get("stream",false),"actual full resident Main/Pet startup"):await end(2);return
	mem("resident_start")
	if role=="host":await host()
	else:await guest()

func host()->void:
	var game=root.get_node("Game")
	var p1=main.player(1).pet
	var cp1:Vector3=game.checkpoint_for(1)
	if not check(net.host(),"real authenticated current-build resident host"):await end(2);return
	mark("host_ready")
	if not check(await wait_for(func():return main.player(2)!=null and net.dungeon_wire.peers.size()==1,180.),"actual remote player and resident dungeon capability"):await end(2);return
	var p2=main.player(2).pet;var cp2:Vector3=game.checkpoint_for(2)
	# Native original known exterior gate approach. No direct room entry.
	var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-lantern-pass-route.json"))
	p2.global_position=vec(route.route[-5])+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("hall_of_mirrors"),100.),"real source Hall mounts while hosting LAN"):await end(3);return
	var site:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors
	var gate:Node3D=site.surface.get_node("Threshold")
	var pad:Node3D=site.surface.get_node("ReturnPad")
	var room:Node3D=site.room
	p2.global_position=pad.global_position+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	if not check(await wait_for(func():return net.dungeon_entry_peer_ready(2,"hall_of_mirrors"),100.),"genuine remote source room+gate preflight ACK"):await end(4);return
	mem("first_preflight")
	mark("gate_goal",ramp_goal(gate,"hall_of_mirrors"))
	if not check(await wait_for(func():return exists("gate_walk_done") and POLICY.in_front(gate,p2,site.row.aperture),50.),"remote ordinary mapped stick moves actual host Pet into native aperture"):await end(5);return
	mark("enter")
	if not check(await wait_for(func():return main.dungeon_has_visit(2) and net.dungeon_combat_peer_ready(2,p2),50.),"remote mapped B commits actual host visit and visual bind ACK"):await end(6);return
	mem("first_native_entry")
	check(room.to_local(p2.global_position).distance_to(Vector3(0,.065,1.6))<.5,"native Hall arrival, real authenticated remote body")
	check(not main.dungeon_has_visit(1) and not p1.has_meta("dungeon_visual_lease") and p2.has_meta("dungeon_visual_lease"),"ordinary outside host view stays separate")
	# Apply the production per-recipient filter to actual native actors
	# and an actual outside seat: no private room coordinate or visible
	# actor escapes its group. The ordinary host's camera stays unchanged.
	var hidden_row:Array=[p2.char_name,p2.global_position,0.,"idle",true,"private"]
	hidden_row.resize(15)
	check(net.dungeon_wire.wire_actor(net,1,p2,hidden_row) and not hidden_row[4] and hidden_row[15]==[] and hidden_row[1].distance_to(pad.global_position)<1.2,"native outside-recipient actor wire strips private position, visibility and scope")
	check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2,"both ordinary saved checkpoints unchanged")
	mark("mirror_goal",room.to_global(Vector3(0,0,9.95)))
	if not check(await wait_for(func():return exists("mirror_walk_done") and (p2.global_position-room.to_global(Vector3(0,0,9.95))).slide(Vector3.UP).length()<.35,65.),"actual ENet movement traverses native bridge to first optic"):await end(7);return
	var before:int=room._angles[0]
	mark("mirror_turn")
	if not check(await wait_for(func():return room._angles[0]==(before+1)%4 and exists("mirror_seen"),35.),"actual mapped remote B turns native mirror and guest sees the host angle"):await end(8);return
	check(game.jui_conversions.row(1).tools.is_empty() and game.jui_conversions.row(2).tools.is_empty(),"one puzzle interaction grants neither wallet a tool")
	# Second real member joins the established group while the guest holds
	# the solved mirror state. The guest parks on the actual western branch.
	mark("park",room_points(room,[Vector3(-2.0,0,9.8)]))
	if not check(await wait_for(func():return exists("parked"),60.),"guest contributes then takes native western branch"):await end(11);return
	p1.global_position=pad.global_position+Vector3.UP*.12;p1.velocity=Vector3.ZERO
	if not check(await local_walk(p1,[gate.to_global(Vector3(0,0,1.3))],.25) and POLICY.in_front(gate,p1,site.row.aperture),"host local real approach to same hidden gate"):await end(12);return
	await local_tap(p1)
	if not check(await wait_for(func():return main.dungeon_has_visit(1),30.),"host joins original visitor group"):await end(12);return
	check(main.dungeon_campaign.session.controller.shared_group_key_for(1,p1)==main.dungeon_campaign.session.controller.shared_group_key_for(2,p2),"host and guest belong to identical real campaign group")
	mark("host_inside")
	mem("shared_native_entry")
	if disconnect_only:
		if not check(await wait_for(func():return exists("guest_sees_shared"),20.),"guest confirms same-room remote body visibility before disconnect"):await end(31);return
		mark("disconnect_now")
		if not check(await wait_for(func():return net.guests.is_empty() and not main.dungeon_has_visit(2) and exists("guest_done"),70.),"actual remote connection loss releases just its room visitor"):await end(27);return
		await frames(10);mem("remote_disconnect_cleanup")
		check(main.dungeon_has_visit(1) and game.checkpoint_for(1)==cp1,"host keeps its room and ordinary checkpoint after in-room guest disconnect")
		main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),20.)
		net.stop();await frames(5);await end(0);return
	if not check(await local_walk(p1,room_points(room,[Vector3(0,0,9.8)])) and await turn(room,p1,0,1,Vector3(0,0,9.95)),"host completes shared central optic after remote turn"):await end(13);return
	if not check(await local_walk(p1,room_points(room,[Vector3(2.3,0,9.8),Vector3(2.3,0,12),Vector3(6,0,12)])) and await turn(room,p1,2,2,Vector3(6.05,0,12)),"native east bridge and second optic by host"):await end(14);return
	if not check(await local_walk(p1,room_points(room,[Vector3(6,0,14.1),Vector3(8,0,14.1),Vector3(8,0,20.8)])) and await turn(room,p1,3,1,Vector3(8,0,20.95)),"native northern violet optic by host"):await end(15);return
	if not check(await local_walk(p1,room_points(room,[Vector3(0,0,20.8)])) and await turn(room,p1,1,1,Vector3(0,0,20.95)) and room._lit==[true,true] and room._open,"native shared optical puzzle complete"):await end(16);return
	var encounter:Node3D=main.dungeon_campaign.session._encounters.hall_of_mirrors
	check(await wait_for(func():return encounter.started and encounter.actors.size()>0,30.),"actual native guardian emergence")
	mark("guards")
	if not check(await fight(room,p1,encounter),"actual native host attack and footwork defeat guardians while guest remains admitted"):await end(17);return
	# Host waits away from shrine: only the earning remote seat takes the tool.
	if not check(await local_walk(p1,room_points(room,[Vector3(2,0,20.8)]),.25),"host makes safe clearance for guest"):await end(18);return
	mem("native_guards_complete")
	mark("tool_path",room_points(room,[Vector3(0,0,9.8),Vector3(2.3,0,9.8),Vector3(2.3,0,12),Vector3(6,0,12),Vector3(6,0,14.1),Vector3(8,0,14.1),Vector3(8,0,20.8),Vector3(2.8,0,20.8),Vector3(2.8,0,26.8),Vector3(0,0,26.8),Vector3(0,0,30)]))
	if not check(await wait_for(func():return exists("at_tool") and (p2.global_position-room.to_global(Vector3(0,0,30))).slide(Vector3.UP).length()<.6,200.),"remote player physically crosses open native portcullis to real tool"):await end(19);return
	mark("take_tool")
	var tool:="hall_optical_tool"
	if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(tool)=="carried" and exists("guest_receipt"),45.),"remote mapped B earns authentic tool and reliable private receipt"):await end(20);return
	check(not game.jui_conversions.row(1).tools.has(tool) and not game.jui_conversions.personal_machine_access(1),"participating host has no phantom tool or automatic machine access")
	mem("native_guest_receipt")
	mark("repeat_take")
	check(await wait_for(func():return exists("repeat_done"),30.) and game.jui_conversions.row(2).tools.get(tool)=="carried","remote repeat pickup cannot mint")
	if not check(await local_walk(p1,room_points(room,[Vector3(0,0,20.8),Vector3(0,0,14.4)]),.20),"host moves clear of exit route"):await end(21);return
	mark("exit_goal",room_points(room,[Vector3(0,0,26.8),Vector3(-2,0,26.8),Vector3(-2,0,20.8),Vector3(0,0,20.8),Vector3(0,0,14.4),Vector3(-2,0,14.4),Vector3(-2,0,9.8),Vector3(0,0,9.8),Vector3(0,0,1.3)]))
	if not check(await wait_for(func():return exists("exit_walk_done") and POLICY.in_front(room.get_node("ExitGate"),p2,site.row.aperture),220.),"remote mapped input physically returns to exit"):await end(9);return
	mark("exit_press")
	if not check(await wait_for(func():return not main.dungeon_has_visit(2) and exists("guest_return"),45.),"mapped remote exit confirms actual return then client camera release"):await end(10);return
	check(p2.global_position.distance_to(pad.global_position)<.6 and not p2.has_meta("dungeon_visual_lease"),"ordinary exact native return pad and remote actor layer restored")
	check(game.checkpoint_for(1)==cp1 and game.checkpoint_for(2)==cp2 and game.jui_conversions.row(2).tools.get(tool)=="carried","no new checkpoint; carried tool persists on real return")
	# Real native Doc proximity and ENet request. Only relocation starts
	# at the established public courtyard; the guest walks the actual route.
	mem("guest_returned")
	var manor:Node3D=main.level.get_node("ScaryMansion")
	p2.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	mark("doc_goal",manor.to_global(Vector3(-4,0,-8)))
	if not check(await wait_for(func():return exists("doc_close") and JUI.at_doc(main,p2),65.),"remote real player walks beside authentic Doc"):await end(22);return
	mark("give_tool")
	if not check(await wait_for(func():return game.jui_conversions.row(2).tools.get(tool)=="delivered" and exists("doc_done"),45.),"authenticated guest delivery via existing reliable personal inventory RPC"):await end(23);return
	mem("doc_delivered")
	check(game.jui_conversions.personal_machine_access(2) and not game.jui_conversions.personal_machine_access(1),"only delivering remote seat gains Doc machine access")
	# Return to original active group and disconnect from inside. Transport
	# release must remove the actual remote visitor, not the host's group.
	p2.global_position=pad.global_position+Vector3.UP*.12;p2.velocity=Vector3.ZERO
	if not check(await wait_for(func():return net.dungeon_entry_peer_ready(2,"hall_of_mirrors"),100.),"remote can prepare Hall again after leaving"):await end(24);return
	mark("reentry_goal",ramp_goal(gate,"hall_of_mirrors"))
	if not check(await wait_for(func():return exists("reentry_walk") and POLICY.in_front(gate,p2,site.row.aperture),65.),"real guest reapproaches original aperture"):await end(25);return
	mark("reentry_press")
	if not check(await wait_for(func():return main.dungeon_has_visit(2) and net.dungeon_combat_peer_ready(2,p2) and exists("reentered"),45.),"guest rejoins retained native group"):await end(26);return
	mem("second_native_entry")
	mark("stale_now")
	# A real connected peer deliberately stops its actual snapshot adapter
	# from acknowledging state. No host timer or ledger is faked.
	if not check(await wait_for(func():return exists("stale_peer") and main.dungeon_has_visit(2) and not net.dungeon_combat_peer_ready(2,p2),8.),"real missing guest room ACK pauses native combat/input readiness"):await end(28);return
	var stale_at:Vector3=p2.global_position;mark("stale_input")
	if not check(await wait_for(func():return exists("stale_input_done"),4.) and (p2.global_position-stale_at).slide(Vector3.UP).length()<.5,"mapped movement while guest room state is stale remains blocked"):await end(28);return
	if not check(await wait_for(func():return not main.dungeon_has_visit(2) and exists("stale_return"),25.),"real 10-second ACK timeout invokes existing native ordinary kettle recovery"):await end(29);return
	check(p2.global_position.distance_to(game.checkpoint_spawn_for(2))<3. and game.checkpoint_for(2)==cp2 and main.dungeon_has_visit(1),"stale recovery affects only remote seat and writes no new ordinary checkpoint")
	mem("native_stale_recovery")
	# The independent fresh disconnect run covers loss from an active room.
	# Do not build a third simultaneous pair of resident-world allocations.
	if not check(await wait_for(func():return exists("guest_done") and net.guests.is_empty(),60.),"guest ends connected stale-recovery trial without retaining a network seat"):await end(30);return
	check(main.dungeon_has_visit(1) and game.checkpoint_for(1)==cp1,"host room remains after remote stale recovery and departure")
	main.dungeon_request_all_returns();await wait_for(func():return not main.dungeon_has_visitors(),20.)
	net.stop();await frames(5);await end(0)

func guest()->void:
	if not check(await wait_for(func():return exists("host_ready"),180.),"resident host available"):await end(2);return
	if not check(net.join("127.0.0.1"),"actual ENet guest connect"):await end(2);return
	if not check(await wait_for(func():return net.is_guest() and main.guest,120.),"same-build welcome assigned actual guest Pet"):await end(3);return
	var cam:Camera3D=main.player(1).cam.cam;var original_mask:=cam.cull_mask
	if not check(await wait_for(func():return exists("gate_goal"),150.),"host prepared source gate"):await end(4);return
	var wire=net.dungeon_wire
	check(wire.prepared and is_instance_valid(wire.room) and wire.room.scene_file_path==CATALOG.approved_site("hall_of_mirrors").interior_scene,"actual preflight scene resource, not placeholder")
	check(is_instance_valid(wire.surface_owner) and wire.surface_owner.gates.has("hall_of_mirrors") and wire.surface_owner.gates.hall_of_mirrors.has_meta("dungeon_lan_surface_replica"),"authentic guest native gate render replica")
	mem("first_preflight")
	var source_gate:Node3D=wire.surface_owner.gates.hall_of_mirrors.get_node("Threshold")
	# Guest is a puppet, so its floor/raycast is not authoritative. Stop
	# at the actual rendered aperture and require host native floor + LOS.
	var gate_until:=Time.get_ticks_msec()+35000
	var at_aperture:=false
	while Time.get_ticks_msec()<gate_until:
		var local:Vector3=source_gate.to_local(main.player(1).pet.global_position)
		if absf(local.x)<=CATALOG.approved_site("hall_of_mirrors").aperture.x*.50+.1 and local.z>=.18 and local.z<=POLICY.MAX_FRONT and absf(local.y)<=.85:
			at_aperture=true;break
		steer(read("gate_goal"));await physics_frame
	release_move();await frames(7)
	check(at_aperture,"actual mapped guest stick enters rendered gate aperture")
	mark("gate_walk_done")
	if not await wait_for(func():return exists("enter")):await end(5);return
	await tap()
	if not check(await wait_for(func():return wire.active_id=="hall_of_mirrors" and wire.token>0,45.),"actual reliable private native room lifecycle"):await end(6);return
	mem("first_native_entry")
	check(is_instance_valid(wire.encounter) and not wire.encounter.authority and wire.room.visible,"guest encounter presentation-only actual scene")
	check(cam.environment!=null and cam.cull_mask==SURFACE.ROOM_MASKS.hall_of_mirrors and main.player(1).pet.has_meta("dungeon_visual_lease"),"actual guest camera and body isolated in Hall")
	var clean:=true
	for collider:CollisionObject3D in wire.room.find_children("*","CollisionObject3D",true,false):
		clean=clean and collider.collision_layer==0 and collider.collision_mask==0
	check(clean,"all guest room native collision objects presentation-only")
	if not await wait_for(func():return exists("mirror_goal"),35.):await end(7);return
	check(await guest_walk(read("mirror_goal"),.15,55.),"real guest stick traverses bridge")
	mark("mirror_walk_done")
	if not await wait_for(func():return exists("mirror_turn"),35.):await end(8);return
	var before:int=wire.room._angles[0];await tap()
	check(await wait_for(func():return is_instance_valid(wire.room) and wire.room._angles[0]==(before+1)%4,25.),"guest sees native host mirror angle change")
	mark("mirror_seen")
	if not await wait_for(func():return exists("park"),35.):await end(11);return
	check(await guest_points(read("park"),.24),"guest parks on native western branch")
	mark("parked")
	if not await wait_for(func():return exists("host_inside"),55.):await end(12);return
	check(await wait_for(func():return wire.actors.size()>=2,25.),"same-room host body receives admitted guest rendering layer")
	mem("shared_native_entry")
	if disconnect_only:
		mark("guest_sees_shared")
		if not await wait_for(func():return exists("disconnect_now"),30.):await end(27);return
		finish_guest_disconnect();return
	if not await wait_for(func():return exists("guards"),160.):await end(13);return
	check(await wait_for(func():return wire.room._open and wire.room._lit==[true,true] and wire.encounter.actors.size()>0,40.),"guest displays native shared puzzle and guardians")
	if not await wait_for(func():return exists("tool_path"),200.):await end(17);return
	mem("native_guards_complete")
	check(wire.encounter.complete and wire.codec.private_eligible,"guest sees host-earned combat completion and own eligibility")
	check(await guest_points(read("tool_path"),.24),"guest sticks traverse actual raised portcullis to tool")
	mark("at_tool")
	if not await wait_for(func():return exists("take_tool"),45.):await end(20);return
	await tap()
	check(await wait_for(func():return wire.codec.private_receipt and not net.guest_jui.is_empty() and net.guest_jui[0].tools.get("hall_optical_tool")=="carried",40.),"guest sees own authentic private receipt and carried inventory")
	mem("native_guest_receipt")
	mark("guest_receipt")
	if not await wait_for(func():return exists("repeat_take"),30.):await end(20);return
	await tap()
	check(net.guest_jui[0].tools.get("hall_optical_tool")=="carried","repeat pickup does not mint")
	mark("repeat_done")
	if not await wait_for(func():return exists("exit_goal"),55.):await end(9);return
	check(await guest_points(read("exit_goal"),.24),"real guest stick returns along native bridge route to exit")
	mark("exit_walk_done")
	if not await wait_for(func():return exists("exit_press"),30.):await end(10);return
	await tap()
	check(await wait_for(func():return wire.token==0 and wire.active_id=="",35.),"reliable host return clears active room")
	check(cam.cull_mask==original_mask and not main.player(1).pet.has_meta("dungeon_visual_lease"),"exact guest camera and visual-body layer restoration")
	mem("guest_returned")
	mark("guest_return")
	if not await wait_for(func():return exists("doc_goal"),35.):await end(22);return
	check(await guest_walk(read("doc_goal"),.24,50.),"guest moves on actual native mansion courtyard")
	mark("doc_close")
	if not await wait_for(func():return exists("give_tool"),30.):await end(23);return
	check(await wait_for(func():return not net.guest_jui.is_empty() and net.guest_jui[1],20.),"guest private projection confirms actual Doc range")
	check(net.request_jui("hall_optical_tool","deliver"),"guest requests actual owned tool delivery")
	check(await wait_for(func():return net.guest_jui_result=="ok" and net.guest_jui[0].tools.get("hall_optical_tool")=="delivered",35.),"guest personal inventory receives delivered result")
	mem("doc_delivered")
	mark("doc_done")
	if not await wait_for(func():return exists("reentry_goal"),120.):await end(24);return
	var second_gate:Node3D=wire.surface_owner.gates.hall_of_mirrors.get_node("Threshold")
	var limit:=Time.get_ticks_msec()+35000
	var second_front:=false
	while Time.get_ticks_msec()<limit:
		var loc:Vector3=second_gate.to_local(main.player(1).pet.global_position)
		if absf(loc.x)<=CATALOG.approved_site("hall_of_mirrors").aperture.x*.50+.1 and loc.z>=.18 and loc.z<=POLICY.MAX_FRONT and absf(loc.y)<=.85:second_front=true;break
		steer(read("reentry_goal"));await physics_frame
	release_move();await frames(7)
	check(second_front,"actual guest reapproaches rendered aperture")
	mark("reentry_walk")
	if not await wait_for(func():return exists("reentry_press"),30.):await end(25);return
	await tap()
	check(await wait_for(func():return wire.token>0 and wire.active_id=="hall_of_mirrors",40.),"actual second reliable room bind")
	mem("second_native_entry")
	mark("reentered")
	if not await wait_for(func():return exists("stale_now"),30.):await end(28);return
	wire.codec.clear_guest()
	mark("stale_peer")
	if not await wait_for(func():return exists("stale_input"),10.):await end(28);return
	Input.action_press("p1_up")
	await create_timer(1.0).timeout
	Input.action_release("p1_up")
	mark("stale_input_done")
	check(await wait_for(func():return wire.token==0 and wire.active_id=="",25.),"actual host timeout releases reliable guest room presentation")
	check(cam.cull_mask==original_mask and not main.player(1).pet.has_meta("dungeon_visual_lease"),"stale-state recovery restores exact guest camera and body layer")
	mem("native_stale_recovery")
	mark("stale_return")
	finish_guest_disconnect()
