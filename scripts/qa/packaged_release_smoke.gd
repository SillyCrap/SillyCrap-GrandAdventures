extends RefCounted
## Explicit headless-only packaged diagnostics. Physical title selection is
## handled separately by the guarded disposable-profile selection helper.
## This observer never creates or changes a save. Normal runtime is untouched.
const GATE=preload("res://scripts/land/cache/package_cache.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const CONTEXT=preload("res://scripts/land/cache/region_cache_context.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const EVIDENCE=preload("res://scripts/qa/packaged_smoke_evidence.gd")
const SELECT=preload("res://scripts/qa/packaged_release_smoke_selection.gd")
var evidence=EVIDENCE.new()
var total:=0
var bad:=0
var physical_total:=0
var physical_bad:=0
func check(ok:bool,label:String):
	total+=1;bad+=int(not ok);evidence.record(("PASS " if ok else "FAIL ")+label)
func physical_check(ok:bool,label:String):
	physical_total+=1;physical_bad+=int(not ok);check(ok,"physical "+label)
func _physical_summary():
	if physical_total>0:evidence.record("SHIPPED_PHYSICAL_STREAM_SMOKE %d/%d"%[physical_total-physical_bad,physical_total])
func _physical(main:Node,package:RefCounted):
	var host=main.world_stream_host;var level=main.level
	physical_check(is_instance_valid(host) and host.admitted and level.get_meta("actual_stream_configured",false),"actual attached certified world host")
	if not is_instance_valid(host):return
	physical_check(main._startup_gate.worker_count==1 and not main._startup_gate.has_request() and not main.startup_world_pending(),"real selected title dispatched exactly one physical world")
	physical_check(main.world_stream_decision.get("mode")=="offline_fresh" and not main.loaded and main.is_playing(),"real disposable fresh selected adventure")
	var seats=main.world_stream_decision.get("seats",[])
	physical_check(seats.size() in [1,2] and main.players.size()==seats.size(),"exact certified selected seat topology")
	for seat in seats:
		var player=main.player(seat)
		physical_check(player!=null and not player.remote and is_instance_valid(player.pet) and level.home.indoors(player.pet.global_position),"actual fresh seat %d in original StumpHome"%seat)
	if seats.size()==1 and main.player(1)!=null:
		var companion=main.larry if main.player(1).pet==main.stiffles else main.stiffles
		physical_check(is_instance_valid(companion) and level.home.indoors(companion.global_position),"actual independent solo companion home")
	physical_check(host.runtimes.size()==2 and host.initial_ready(),"actual native paired terrain and scatter providers")
	for i in host.runtimes.size():
		var runtime=host.runtimes[i];var count=runtime.ids().size();var ready:=0
		for key in runtime.ids():ready+=int(runtime.state(key)==2)
		evidence.record("SHIPPED_PHYSICAL_TERRAIN "+("lower" if i==0 else "high")+" ready="+str(ready)+" total="+str(count)+" far="+str(runtime._far.size())+" scatter_rows="+str(runtime.scatter_stream._rows.size()))
		physical_check(count==(129 if i==0 else 343) and ready>0 and ready<count and runtime._far.size()>0,"actual unloaded terrain near/collision cells retained as far proxy")
	physical_check(package.verify_live_owners(level,host.building_owners,host.cave_owners),"all attached qualified owner identities exact signed source/key/transform/plan")
	var cold:=0;var resident:=0;var owner_ok:=true
	for n in host.building_owners:
		if n.resident():
			resident+=1;var body=n.body()
			owner_ok=owner_ok and body!=null and body.is_inside_tree() and PhysicsServer3D.body_get_space(body.get_rid())==n.get_world_3d().space and PhysicsServer3D.body_get_shape_count(body.get_rid())==n._expected_shapes and n.admissions()==1 and not n.fallback_used()
		elif n.state()==n.State.PROXY:
			cold+=1;owner_ok=owner_ok and n.has_node("Far") and not n.has_node("Near") and not n.has_node("Body") and n.admissions()==0
		else:owner_ok=false
	evidence.record("SHIPPED_PHYSICAL_BUILDINGS cold="+str(cold)+" resident="+str(resident)+" total="+str(host.building_owners.size()))
	physical_check(host.building_owners.size()==21 and cold>0 and cold+resident==21 and owner_ok,"actual Far-only building owners, no premature full load or fallback")
	if host.cave_owners.size()==1:
		var cave=host.cave_owners[0];var state=cave.status()
		evidence.record("SHIPPED_PHYSICAL_CAVE "+str(state))
		physical_check(cave.state==cave.State.COLD and cave._near_loads==0 and state.physical_shape_count==1 and state.near_blocks==0,"actual Queen Cave high hall resource and deep collision still cold")
	else:physical_check(false,"actual one Queen Cave rock owner")
	var live:Dictionary=main.get_tree().root.get_node("Game").get("_checkpoint_site_pads")
	var registry=package.registry();var matched:=0;var exact:=true
	for center in registry.get("pads",{}):
		if not live.has(center):exact=false;continue
		var a=registry.pads[center];var b=live[center]
		if a.size()!=b.size():exact=false;continue
		var same:=true
		for i in a.size():same=same and a[i].is_equal_approx(b[i])
		exact=exact and same;matched+=int(same)
	evidence.record("SHIPPED_PHYSICAL_CHECKPOINTS actual_fires="+str(level.campfires.size())+" live_groups="+str(live.size())+" signed_stable_groups="+str(registry.get("pads",{}).size())+" matched="+str(matched))
	physical_check(exact and matched>0 and matched==registry.pads.size() and level.campfires.size()==load("res://scripts/checkpoint_bear.gd").registered_ids().size(),"all original fires and exact signed stable checkpoint pads registered while cave cold")
	for fire in level.campfires:
		physical_check(fire.seat_pads.size()==5,"actual five seat pads at "+String(fire.name))
	physical_check(is_instance_valid(level.find_child("BeeCaveDryFloorFire",true,false)),"actual original cave fire remains resident without deep hall")
# Native package-only late provider proof. Explicit owner requests use the
# actual local P1 actor and original sockets/cave centerline, not teleports.
# This does not claim that the player walked those distant routes.
func _physical_late(main:Node,package:RefCounted):
	if not SELECT.guarded_selected_profile():
		physical_check(false,"late diagnostic missing actual isolated selected-profile marker");return
	var host=main.world_stream_host;var player=main.player(1)
	if not is_instance_valid(host) or player==null or player.remote or not is_instance_valid(player.pet):
		physical_check(false,"late diagnostic actual local P1 unavailable");return
	var actor=player.pet;var gate=package._gate;var source=package.building_source();var tree=main.get_tree()
	var save=load("res://scripts/save_game.gd");var graphics=load("res://scripts/game_graphics.gd")
	var previous_handheld=FINE.handheld
	# Actual menu setting API records desired future material profile, while
	# current physical world must retain the sealed compatible build profile.
	save.set_setting("material_quality",1);graphics.material_settings(1)
	physical_check(save.get_setting("material_quality")==1 and not FINE.plain_materials() and FINE.handheld==previous_handheld and host.material_deferred_notice and package.is_verified_for_stream() and package._gate==gate and package.building_source()==source,"incompatible material preference deferred; captured full-profile package remains live")
	var initial_reads=gate.smoke_building_reads()
	var regions={}
	for region in ["LanternTown","JadeValley","HoneyBog"]:
		var chosen:Node3D
		for owner in host.building_owners:
			if String(owner.get_parent().name)!=region or owner.state()!=owner.State.PROXY:continue
			var sockets=owner.get_meta("sockets",{})
			if sockets.get("door") is Vector3 and sockets.get("inside") is Vector3:
				chosen=owner;break
		if not is_instance_valid(chosen):
			physical_check(false,"late original cold portal unavailable in "+region);continue
		var sockets=chosen.get_meta("sockets",{});var at:Vector3=chosen.to_global(sockets.door)
		if not host.request_actual_portal(actor,chosen,"door",at):
			for i in 180:
				if chosen.resident():break
				await tree.physics_frame
		var body=chosen.body();var inside:Vector3=chosen.to_global(sockets.inside)
		var ray=PhysicsRayQueryParameters3D.create(inside+Vector3.UP,inside-Vector3.UP,1)
		var hit=chosen.get_world_3d().direct_space_state.intersect_ray(ray)
		var decoded=gate.smoke_building_reads()
		var ok=not initial_reads.has(chosen._key) and int(decoded.get(chosen._key,0))==1 and chosen.resident() and chosen.admissions()==1 and not chosen.fallback_used() and is_instance_valid(body) and PhysicsServer3D.body_get_space(body.get_rid())==chosen.get_world_3d().space and PhysicsServer3D.body_get_shape_count(body.get_rid())==chosen._expected_shapes and not hit.is_empty() and hit.collider==body and package._gate==gate
		physical_check(ok,"late original named portal exact native body/floor via sealed package "+region+"/"+String(chosen.name))
		evidence.record("SHIPPED_PHYSICAL_LATE_BUILDING "+region+"/"+String(chosen.name)+" key="+chosen._key+" shapes="+str(chosen._expected_shapes)+" floor="+str(hit.get("position",Vector3.INF))+" fallback="+str(chosen.fallback_used()))
		if ok:regions[region]=true
	var after_reads=gate.smoke_building_reads();var newly_decoded:=0;var exact_new:=true
	for key in after_reads:
		if initial_reads.has(key):continue
		newly_decoded+=1
		exact_new=exact_new and package._keys.has(key) and int(after_reads[key])==1
	physical_check(regions.size()==3 and newly_decoded>=3 and exact_new,"three distinct actual late portals and only admitted physical cohort full keys decoded exactly once")
	evidence.record("SHIPPED_PHYSICAL_LATE_KEYS actual_new="+str(newly_decoded)+" total_decoded="+str(after_reads.size()))
	if host.cave_owners.size()==1:
		var cave=host.cave_owners[0];var fire=main.level.find_child("BeeCaveDryFloorFire",true,false);var fire_id=fire.get_instance_id() if is_instance_valid(fire) else 0
		var passage=load("res://scripts/bee_cave_passage.gd");var at:Vector3=passage.ROUTE[-1]+Vector3.UP*.12
		var was_cold=cave.state==cave.State.COLD and cave._near_loads==0
		for i in 240:
			var permit=host.sweep(at,at,.55,1.7,actor)
			if permit and cave.state==cave.State.READY:break
			await tree.physics_frame
		var status=cave.status();var body=cave.body
		var same_fire=main.level.find_child("BeeCaveDryFloorFire",true,false)
		physical_check(was_cold and cave.state==cave.State.READY and status.near_resource_loads==1 and status.near_blocks==18 and status.proxy_blocks==0 and status.physical_shape_count==2 and is_instance_valid(body) and PhysicsServer3D.body_get_space(body.get_rid())==cave.get_world_3d().space and PhysicsServer3D.body_get_shape_count(body.get_rid())==2 and package._gate==gate,"late actual original cave approach wakes exact high hall and native deep collision once")
		physical_check(fire_id!=0 and is_instance_valid(same_fire) and same_fire.get_instance_id()==fire_id and same_fire.seat_pads.size()==5,"original cave checkpoint identity/pads preserved after deep room wake")
		evidence.record("SHIPPED_PHYSICAL_LATE_CAVE "+str(status)+" fire_identity="+str(fire_id))
	else:physical_check(false,"late actual cave owner unavailable")
	# Return this disposable preference to explicit Full, not any real save.
	save.set_setting("material_quality",2);graphics.material_settings(2)
	physical_check(save.get_setting("material_quality")==2 and not FINE.plain_materials() and not host.material_deferred_notice and package.is_verified_for_stream() and package._gate==gate and package.building_source()==source,"equivalent explicit Full remains same immutable gate after late admissions")
func _visit(node:Node,roots:Array,admitted:Array):
	if node.has_meta("land"):roots.append(node)
	if node.has_meta("region_cache_geometry") or node.has_meta("region_cache_scatter"):admitted.append(node)
	for child in node.get_children():_visit(child,roots,admitted)
func run(main:Node):
	var tree=main.get_tree()
	if not evidence.open():
		push_error("Packaged smoke evidence could not be opened");tree.quit(1);return
	evidence.record("SHIPPED_SMOKE_BEGIN version="+str(ProjectSettings.get_setting("application/config/version",""))+" engine="+str(Engine.get_version_info().string))
	for i in 20:await tree.physics_frame
	var physical=main.world_stream_decision.get("stream",false) if "world_stream_decision" in main else false
	var required="--cache-release-smoke-require-physical" in OS.get_cmdline_user_args()
	var package=main._world_stream_package if "_world_stream_package" in main else null
	if physical:
		var deadline=Time.get_ticks_msec()+120000
		while not main.is_playing() and Time.get_ticks_msec()<deadline:await tree.process_frame
	var gate=package._gate if physical and is_instance_valid(package) else GATE.shared(FINE.lite,FINE.plain_materials(),FINE.handheld)
	if gate==null and not physical and not FINE.lite and not FINE.plain_materials() and FINE.handheld==0:gate=GATE.shared(false,false,-1)
	check(not required or physical,"required physical package cannot pass ordinary fallback")
	check(OS.has_feature("template") and not OS.is_debug_build(),"official non-debug exported runtime")
	check(GATE.requested() and gate!=null,"automatic embedded exact package gate")
	check(is_instance_valid(main.level) and main.level.is_inside_tree() and is_instance_valid(main.pause) and not main.loaded and (main.is_playing() if physical else main.state==0),"actual registered world and expected original title/adventure state")
	if gate==null or not is_instance_valid(main.level):
		evidence.record("SHIPPED_CACHE_SMOKE %d/%d"%[total-bad,total]);evidence.finish();tree.quit(1);return
	var level=main.level
	if physical and is_instance_valid(package):_physical(main,package)
	elif required:physical_check(false,"no actual certified physical package")
	var roots:Array=[];var admitted:Array=[]
	_visit(level,roots,admitted)
	var pieces=CONTEXT.new().REGIONS
	for region in pieces:
		var piece=load(pieces[region])
		var match_=roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		check(match_.size()==1 and match_[0].has_meta("region_cache_geometry") and match_[0].has_meta("region_cache_scatter"),"actual registered exact geometry/scatter "+region)
	check(admitted.size()==pieces.size(),"only the six approved live Works roots admitted")
	var stats=BAKE.stats()
	var building_count:=0
	for path in gate._manifest.artifacts:
		if str(path).begins_with("buildings/"):building_count+=1
	evidence.record("SHIPPED_BUILDING_STATS "+JSON.stringify(stats)+" expected_records="+str(building_count)+" actual_distinct_maker_keys="+str(MAKER._kept.size()))
	var deferred=package._keys if physical and is_instance_valid(package) else {}
	var signed_keys={};var expected_eager={};var verified_count:=0
	for path in gate._manifest.artifacts:
		if not str(path).begins_with("buildings/"):continue
		if not gate.artifact_path(path).is_empty():verified_count+=1
		var key=String(path).get_file().get_basename();signed_keys[key]=true
		if not deferred.has(key):expected_eager[key]=true
	var decoded=gate.smoke_building_reads();var exact_keys:=true;var eager_calls:=0;var already_awake:=0
	for key in expected_eager:
		if not decoded.has(key):exact_keys=false;continue
		eager_calls+=int(decoded[key])
	for key in decoded:
		if deferred.has(key):
			already_awake+=1;exact_keys=exact_keys and int(decoded[key])==1
		elif not expected_eager.has(key):exact_keys=false
	for key in deferred:
		if not signed_keys.has(key):exact_keys=false
	# Distinct full pack keys, not repeated ordinary instances. A physical
	# owner already awakened by actual initial registration is separately
	# counted, not misreported as an ordinary BAKE cache hit or cold load.
	check(building_count==69 and verified_count==building_count and signed_keys.size()==69 and deferred.size()==(21 if physical else 0) and expected_eager.size()==69-deferred.size() and exact_keys and decoded.size()==expected_eager.size()+already_awake and stats.hits==eager_calls and stats.misses==0 and stats.writes==0 and stats.source_ms==0.0,"all69 signed standard payload bytes and exact actual distinct eager/stream owner decoded-key accounting; no source scans/writes")
	evidence.record("SHIPPED_STANDARD_BUILDINGS verified="+str(verified_count)+" eager_distinct="+str(expected_eager.size())+" eager_cache_hits="+str(stats.hits)+" deferred_owner_keys="+str(deferred.size())+" already_awake="+str(already_awake)+" genuinely_cold="+str(deferred.size()-already_awake))
	if physical and is_instance_valid(package):
		var live_resident=main.world_stream_host.building_owners.filter(func(n):return n.resident()).size()
		physical_check(already_awake==live_resident,"decoded deferred full-key census equals actual already-native owner cohort")
		await _physical_late(main,package)
	var roads={
		"lantern":[Vector2(0,20),Vector2(0,30),Vector2(0,42)],
		"jade":[Vector2(-84.4,-65),Vector2(-84.4,-70),Vector2(-84.4,-74)],
		"bog":[Vector2(-150,-80),Vector2(-150,-95),Vector2(-153,-110)],
		"farm":[Vector2(47.4,27.4),Vector2(60.2,30.2),Vector2(62,39)],
		"dock":[Vector2(52.5,-45.8),Vector2(52.6,-49),Vector2(53.2,-52.6)],
		"stump":[Vector2(-258,-13),Vector2(-246,-24),Vector2(-239,-36)]}
	var space=level.get_world_3d().direct_space_state
	for region in roads:
		var piece=load(pieces[region])
		for at in roads[region]:
			var y:float=piece.ground_y(at.x,at.y)
			var ray=PhysicsRayQueryParameters3D.create(Vector3(at.x,y+2.5,at.y),Vector3(at.x,y-2.5,at.y),1)
			if physical and is_instance_valid(main.world_stream_host) and main.player(1)!=null:
				var host=main.world_stream_host
				for step in 180:
					if host.sweep(Vector3(at.x,y,at.y),Vector3(at.x,y,at.y),.55,1.7,main.player(1).pet):break
					await tree.physics_frame
			var hit=space.intersect_ray(ray)
			evidence.record("SHIPPED_ROUTE_RAY "+region+" "+str(at)+" plan_y="+str(y)+" hit="+str(hit.get("position",Vector3.INF)))
			check(not hit.is_empty() and absf(hit.position.y-y)<2.5,"registered native route "+region+" "+str(at))
	var lantern=load(pieces.lantern);var jade=load(pieces.jade);var bog=load(pieces.bog)
	check(is_finite(lantern.water_y(Vector2(31,5))) and lantern._land.rivers.size()==3 and jade._land.rivers.size()==1 and bog._land.lakes.size()==1,"live analytic river/lake topology")
	var honey=load("res://scripts/liquid/liquid.gd").under(Vector3(-193,bog.HONEY-0.1,-94))
	check(not honey.is_empty() and honey[0]=="honey" and is_equal_approx(float(honey[1]),bog.HONEY),"actual live honey registration")
	var net=level.passenger_network
	check(is_instance_valid(net) and net.ferries.size()==2 and net.saddles.size()==4 and net.landings.size()==4,"actual attached ferry registration")
	if is_instance_valid(net):
		for ferry in net.ferries:
			check(ferry.is_inside_tree() and ferry.main==main and ferry.is_physics_processing(),"actual attached ferry "+ferry.name)
			for i in 4:check(ferry.dock_saddle(i).is_finite() and ferry.dock_landing(i).is_finite(),"finite actual ferry landing "+str(i))
	_physical_summary()
	evidence.record("SHIPPED_CACHE_SMOKE %d/%d"%[total-bad,total])
	evidence.finish()
	# The explicit diagnostic started the actual weather loops. Observe a
	# normal audio stop/drain before native teardown; never turn a signal or
	# leak into a passing process result in the external launcher.
	var sfx=tree.root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await tree.create_timer(.5).timeout
	tree.quit(int(bad>0))
