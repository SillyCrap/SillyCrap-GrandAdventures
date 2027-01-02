extends RefCounted
## Explicit headless-only packaged diagnostics. Physical title selection is
## handled separately by the guarded disposable-profile selection helper.
## Only the explicitly guarded disposable selected profile may exercise normal
## checkpoint arrivals. User saves and normal runtime are untouched.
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
	physical_check(seats.size() in [1,2] and package.permits_mode("offline_fresh",seats.size()) and main.players.size()==seats.size(),"exact certified selected seat topology")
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
		var owner_name:="lower" if i==0 else "high"
		var expected:=129 if i==0 else 343
		if package.claims_bound_split():
			var binding:Dictionary=package.bound_split_owner_binding(owner_name)
			expected=int(binding.get("record",{}).get("mesh_cells",-1))
			physical_check(runtime.get_script().resource_path=="res://scripts/land/bound_baked_runtime.gd" and runtime._certified_permit==package and runtime._certified_owner==owner_name and runtime._bound.cell_count()==expected,"sealed compact terrain provider identity "+owner_name)
		physical_check(count==expected and ready>0 and ready<count and runtime._far.size()>0,"actual unloaded terrain near/collision cells retained as far proxy")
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
	var signed_owner_count:int=package._owner_rows.size()
	var expected_owner_count:=signed_owner_count
	if package.claims_bound_split():
		for row in [["JadeValley",host.cold_jade_qa],["HoneyBog",host.cold_bog_qa]]:
			var adapter=row[1]
			if is_instance_valid(adapter) and adapter.state!=adapter.State.READY:
				for id in package._owner_rows:
					if id.begins_with(row[0]+"/"):expected_owner_count-=1
	physical_check(signed_owner_count==21 and host.building_owners.size()==expected_owner_count and cold>0 and cold+resident==expected_owner_count and owner_ok,"actual Far-only building owners, no premature full load or fallback")
	if host.cave_owners.size()==1:
		var cave=host.cave_owners[0];var state=cave.status()
		evidence.record("SHIPPED_PHYSICAL_CAVE "+str(state))
		physical_check(cave.state==cave.State.COLD and cave._near_loads==0 and state.physical_shape_count==1 and state.near_blocks==0,"actual Queen Cave high hall resource and deep collision still cold")
	else:physical_check(false,"actual one Queen Cave rock owner")
	var live:Dictionary=main.get_tree().root.get_node("Game").get("_checkpoint_site_pads")
	var registry=package.registry();var matched:=0;var exact:=true
	var omitted:Dictionary={}
	var omitted_sites:Dictionary={}
	if package.claims_bound_split():
		var regional:Dictionary=host._certified_regional_cold_aliases(registry)
		exact=regional.get("ok",false)
		for id in regional.get("groups",{}):
			omitted_sites[id]=true
			for alias in regional.groups[id]:
				if omitted.has(alias) or live.has(alias) or not registry.pads.has(alias):exact=false
				omitted[alias]=true
		var cold_sites:Array=level.passenger_network.cold_checkpoint_sites() if is_instance_valid(level.passenger_network) else []
		var city=level.high.get_node_or_null("Three Lantern City")
		var city_sites:Dictionary=host._ordinary_city_cold_sites(city,registry)
		exact=exact and city_sites.get("ok",false)
		cold_sites.append_array(city_sites.get("sites",[]))
		if is_instance_valid(level.ridge):cold_sites.append_array(level.ridge.cold_checkpoint_sites())
		if is_instance_valid(level.farm):cold_sites.append_array(level.farm.cold_checkpoint_sites())
		var signed_sites:Dictionary=load("res://scripts/world/spawn_region_interest.gd").certified_site_keys(registry)
		for site in cold_sites:
			var alias= signed_sites.get(site)
			if omitted_sites.has(site) or not alias is Vector3i or omitted.has(alias) or live.has(alias) or not registry.pads.has(alias):exact=false;continue
			omitted_sites[site]=true;omitted[alias]=true
		exact=exact and host.selected_dispatch_ready() and live.size()==int(registry.get("original_registered_groups",-1))-omitted.size()
	for center in registry.get("pads",{}):
		if omitted.has(center):continue
		if not live.has(center):exact=false;continue
		var a=registry.pads[center];var b=live[center]
		if a.size()!=b.size():exact=false;continue
		var same:=true
		for i in a.size():same=same and a[i].is_equal_approx(b[i])
		exact=exact and same;matched+=int(same)
	evidence.record("SHIPPED_PHYSICAL_CHECKPOINTS actual_fires="+str(level.campfires.size())+" live_groups="+str(live.size())+" signed_stable_groups="+str(registry.get("pads",{}).size())+" matched="+str(matched))
	physical_check(exact and matched>0 and matched==registry.pads.size()-omitted.size() and level.campfires.size()==load("res://scripts/checkpoint_bear.gd").registered_ids().size()-omitted_sites.size(),"actual original fires and exact signed stable checkpoint pads; omitted only authenticated cold sites")
	evidence.record("SHIPPED_PHYSICAL_CHECKPOINTS_COLD sites="+str(omitted_sites.keys())+" aliases="+str(omitted.size()))
	for fire in level.campfires:
		physical_check(fire.seat_pads.size()==5,"actual five seat pads at "+String(fire.name))
	var cave_fire=level.find_child("BeeCaveDryFloorFire",true,false)
	var interior_ok:=not is_instance_valid(cave_fire) if omitted_sites.has("bee_cave_interior") else _signed_fire(package,cave_fire)
	physical_check(interior_ok and (not is_instance_valid(cave_fire) or cave_fire.get_meta("checkpoint_site","")=="bee_cave_interior"),"actual original interior cave checkpoint resident with signed pads or explicitly sealed cold interior site")
## Verify actual authored center and all five live pads against the immutable registry.
func _signed_fire(package:RefCounted,fire:Node)->bool:
	if not is_instance_valid(fire) or not fire.has_method("checkpoint_position") or fire.seat_pads.size()!=5:return false
	var center:Vector3=fire.checkpoint_position()
	var key:=Vector3i((center*10.).round())
	var signed_pads:Dictionary=package.registry().get("pads",{})
	var live:Dictionary=fire.get_tree().root.get_node("Game").get("_checkpoint_site_pads")
	var same=load("res://scripts/world/bound_named_checkpoint_qa.gd")
	return signed_pads.has(key) and live.has(key) and same._same_pads(signed_pads[key],fire.seat_pads) and same._same_pads(live[key],fire.seat_pads)

func _normal_arrival(main:Node,package:RefCounted,actor:CharacterBody3D,fire:Node)->bool:
	if not SELECT.guarded_selected_profile() or not _signed_fire(package,fire) or main.player(1)==null or main.player(1).pet!=actor:return false
	var tree=main.get_tree();var host=main.world_stream_host
	var at:Vector3=fire.seat_pads[0]
	var deadline=Time.get_ticks_msec()+30000
	while (actor.dozing or main.in_cutscene or main.has_node("StumpMorning")) and Time.get_ticks_msec()<deadline:await tree.physics_frame
	if actor.dozing or main.in_cutscene or main.has_node("StumpMorning"):return false
	var g=tree.root.get_node("Game")
	g.set_checkpoint(fire.checkpoint_position(),1)
	if not g.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()) or not g.checkpoint_spawn_for(1).is_equal_approx(at):return false
	actor.forced={"move":Vector3.ZERO}
	actor.respawn()
	deadline=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline:
		await tree.physics_frame
		if not actor._stream_respawn_pending and actor.is_on_floor() and actor.global_position.distance_to(at)<3.:break
	var exclusion:Array[RID]=[actor.get_rid()]
	var hit:Dictionary=host._native_floor_at(actor.get_world_3d().direct_space_state,at-Vector3.UP,1.,exclusion)
	var ok:bool=not actor._stream_respawn_pending and actor.is_on_floor() and actor.global_position.distance_to(at)<3. and host._floor_owner(hit) and absf(at.y-hit.position.y-1.)<=.035 and host._registered_floor_ready(actor,at)
	evidence.record("SHIPPED_PHYSICAL_NORMAL_ARRIVAL "+String(fire.name)+" ready="+str(ok)+" actor="+str(actor.global_position)+" expected="+str(at)+" excluded_floor="+str(hit.get("position",Vector3.INF)))
	return ok

## Only a genuine selected, sealed regional pad can request this diagnostic
## mount. It exercises the native owner path, followed by normal guarded checkpoint respawn.
func _late_region(main:Node,package:RefCounted,actor:CharacterBody3D,region:String)->bool:
	if not SELECT.guarded_selected_profile() or not package.claims_bound_split() or region not in ["jade","bog"]:return false
	var host=main.world_stream_host
	var adapter=host.cold_jade_qa if region=="jade" else host.cold_bog_qa
	if not is_instance_valid(adapter):return true # already normally resident; portal proof still required
	var site:="jade_valley" if region=="jade" else "honey_bog"
	var binding:Dictionary=package.bound_region_binding(region)
	var row:Dictionary=binding.get("record",{}).get("checkpoints",{}).get(site,{})
	var pads:Variant=row.get("pads")
	if not pads is PackedVector3Array or pads.size()!=5 or not row.get("aliases") is Array or not row.get("owners") is Array or row.owners.size()!=5 or not adapter.runtime_allowed():return false
	var at:Vector3=pads[0]
	if not at.is_finite() or not adapter.requires_arrival(at):return false
	var was_cold:bool=adapter.state==adapter.State.COLD
	var tree=main.get_tree()
	var deadline:=Time.get_ticks_msec()+120000
	while adapter.state!=adapter.State.READY and Time.get_ticks_msec()<deadline:
		if adapter.state==adapter.State.FAILED:return false
		adapter.direct_ready(at)
		await tree.physics_frame
	if adapter.state!=adapter.State.READY:return false
	var allowed:=false
	deadline=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline:
		if host.sweep(at,at+Vector3.DOWN*1.35,.55,1.7,actor):
			allowed=true;break
		await tree.physics_frame
	if not allowed:return false
	var live:Dictionary=tree.root.get_node("Game").get("_checkpoint_site_pads")
	var named=load("res://scripts/world/bound_named_checkpoint_qa.gd")
	for alias in row.aliases:
		if not live.has(alias) or not named._same_pads(live[alias],pads):return false
	var fire=main.level.find_child(row.get("fire",""),true,false)
	# The same production pre-publication posture must still be true on a
	# synchronized physics tick, before the player occupies the landing pad.
	await tree.physics_frame
	await tree.process_frame
	var exact:bool=adapter._exact_ready() if region=="jade" else adapter._exact_ready(main)
	var no_exclusions:Array[RID]=[]
	var exclusions:Array[RID]=[actor.get_rid()]
	var raw:Dictionary=host._native_floor_at(main.level.get_world_3d().direct_space_state,at-Vector3.UP,1.,no_exclusions)
	var hit:Dictionary=host._native_floor_at(actor.get_world_3d().direct_space_state,at-Vector3.UP,1.,exclusions)
	var original:Dictionary=adapter.original if region=="jade" else adapter.original.get(site,{})
	var same_original:bool=original.get("center")==row.get("center") and named._same_pads(original.get("pads",PackedVector3Array()),pads) and original.get("owners")==row.get("owners")
	var pre_arrival:bool=exact and same_original and actor.get_world_3d().space==main.level.get_world_3d().space and host._owner_name(raw)==row.owners[0] and host._owner_name(hit)==row.owners[0] and host._registered_floor_ready(actor,at) and _signed_fire(package,fire) and named._same_pads(fire.seat_pads,pads) and package.verify_live_owners(main.level,host.building_owners,host.cave_owners)
	evidence.record("SHIPPED_PHYSICAL_LATE_REGION "+region+" cold="+str(was_cold)+" exact_production="+str(exact)+" same_original="+str(same_original)+" original_pad="+str(original.get("pads",PackedVector3Array()))+" raw_floor="+str(raw.get("position",Vector3.INF))+" excluded_floor="+str(hit.get("position",Vector3.INF))+" expected="+str(at)+" owner="+str(host._owner_name(hit))+" pre_arrival="+str(pre_arrival))
	var arrived:=false
	if pre_arrival:arrived=await _normal_arrival(main,package,actor,fire)
	var ok:bool=pre_arrival and arrived
	return ok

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
	var opening_deadline=Time.get_ticks_msec()+30000
	while (actor.dozing or main.in_cutscene or main.has_node("StumpMorning")) and Time.get_ticks_msec()<opening_deadline:await tree.physics_frame
	var awake:bool=not actor.dozing and not main.in_cutscene and not main.has_node("StumpMorning")
	physical_check(awake,"actual original opening wake before any late route requests")
	if not awake:return
	var save=load("res://scripts/save_game.gd");var graphics=load("res://scripts/game_graphics.gd")
	var previous_handheld=FINE.handheld
	var previous_plain=FINE.plain_materials()
	# Actual menu setting API records desired future material profile, while
	# current physical world must retain the sealed compatible build profile.
	var incompatible:=2 if previous_plain else 1
	save.set_setting("material_quality",incompatible);graphics.material_settings(incompatible)
	physical_check(save.get_setting("material_quality")==incompatible and FINE.plain_materials()==previous_plain and FINE.handheld==previous_handheld and (not host.material_deferred_notice if graphics.deck_native_profile() else host.material_deferred_notice) and package.is_verified_for_stream() and package._gate==gate and package.building_source()==source,"incompatible material preference deferred; captured exact-profile package remains live")
	var initial_reads=gate.smoke_building_reads()
	var regions={}
	for region in ["LanternTown","JadeValley","HoneyBog"]:
		if package.claims_bound_split() and region!="LanternTown":
			var region_ok=await _late_region(main,package,actor,"jade" if region=="JadeValley" else "bog")
			physical_check(region_ok,"actual sealed regional pad, owner, full-body landing and attached cohort "+region)
			if not region_ok:continue
		var chosen:Node3D
		for owner in host.building_owners:
			if String(owner.get_parent().name)!=region or owner.state()!=owner.State.PROXY:continue
			var sockets=owner.get_meta("sockets",{})
			if sockets.get("door") is Vector3 and sockets.get("inside") is Vector3:
				chosen=owner;break
		if not is_instance_valid(chosen):
			physical_check(false,"late original cold portal unavailable in "+region);continue
		var before_portal=gate.smoke_building_reads()
		var sockets=chosen.get_meta("sockets",{});var at:Vector3=chosen.to_global(sockets.door)
		if not host.request_actual_portal(actor,chosen,"door",at):
			for i in 180:
				if chosen.resident():break
				await tree.physics_frame
		var body=chosen.body();var inside:Vector3=chosen.to_global(sockets.inside)
		var ray=PhysicsRayQueryParameters3D.create(inside+Vector3.UP,inside-Vector3.UP,1)
		var hit=chosen.get_world_3d().direct_space_state.intersect_ray(ray)
		var decoded=gate.smoke_building_reads()
		var ok=not before_portal.has(chosen._key) and int(decoded.get(chosen._key,0))==1 and chosen.resident() and chosen.admissions()==1 and not chosen.fallback_used() and is_instance_valid(body) and PhysicsServer3D.body_get_space(body.get_rid())==chosen.get_world_3d().space and PhysicsServer3D.body_get_shape_count(body.get_rid())==chosen._expected_shapes and not hit.is_empty() and hit.collider==body and package._gate==gate
		physical_check(ok,"late original named portal exact native body/floor via sealed package "+region+"/"+String(chosen.name))
		evidence.record("SHIPPED_PHYSICAL_LATE_BUILDING "+region+"/"+String(chosen.name)+" key="+chosen._key+" shapes="+str(chosen._expected_shapes)+" floor="+str(hit.get("position",Vector3.INF))+" fallback="+str(chosen.fallback_used()))
		if ok:regions[region]=chosen._key
	var after_reads=gate.smoke_building_reads();var newly_decoded:=0;var exact_new:=true
	for key in after_reads:
		if initial_reads.has(key):continue
		newly_decoded+=1
		if package.claims_bound_split():
			exact_new=exact_new and gate._manifest.artifacts.has("buildings/"+key+".res") and int(after_reads[key])>0
			if package._keys.has(key):exact_new=exact_new and int(after_reads[key])==1
		else:exact_new=exact_new and package._keys.has(key) and int(after_reads[key])==1
	for key in regions.values():
		exact_new=exact_new and int(after_reads.get(key,0))==1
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
		physical_check(was_cold and cave.state==cave.State.READY and status.near_resource_loads==(0 if cave._mobile_profile else 1) and status.near_blocks==cave._proof.hall_blocks and status.proxy_blocks==0 and status.physical_shape_count==2 and is_instance_valid(body) and PhysicsServer3D.body_get_space(body.get_rid())==cave.get_world_3d().space and PhysicsServer3D.body_get_shape_count(body.get_rid())==2 and package._gate==gate,"late actual original cave approach wakes exact high hall and native deep collision once")
		physical_check(fire_id!=0 and is_instance_valid(same_fire) and same_fire.get_instance_id()==fire_id and same_fire.seat_pads.size()==5,"original cave checkpoint identity/pads preserved after deep room wake")
		evidence.record("SHIPPED_PHYSICAL_LATE_CAVE "+str(status)+" fire_identity="+str(fire_id))
	else:physical_check(false,"late actual cave owner unavailable")
	# Return this disposable preference to explicit Full, not any real save.
	var restored:=1 if previous_plain else 2
	save.set_setting("material_quality",restored);graphics.material_settings(restored)
	physical_check(save.get_setting("material_quality")==restored and FINE.plain_materials()==previous_plain and not host.material_deferred_notice and package.is_verified_for_stream() and package._gate==gate and package.building_source()==source,"equivalent explicit material profile remains same immutable gate after late admissions")
func _visit(node:Node,roots:Array,admitted:Array):
	if node.has_meta("land"):roots.append(node)
	if node.has_meta("region_cache_geometry") or node.has_meta("region_cache_scatter"):admitted.append(node)
	for child in node.get_children():_visit(child,roots,admitted)
## Pure inventory envelope check, not a source or native certificate.
static func typed_inventory_ok(inv:Variant,actual:int,verified:int,keys:Dictionary)->bool:
	if not inv is Dictionary or inv.size()!=3 or inv.get("schema")!=1:return false
	var count:Variant=inv.get("count")
	var digest:Variant=inv.get("native_record_sha256")
	if not (count is int or count is float) or not is_finite(float(count)) or float(count)!=floorf(float(count)) or count<=0:return false
	if not digest is String or digest.length()!=64 or not digest.is_valid_hex_number(false):return false
	for key in keys:
		if not key is String or key.length()!=64 or not key.is_valid_hex_number(false):return false
	return actual==int(count) and verified==actual and keys.size()==actual

# Existing ordinary farm and ridge owners are genuinely proximity-driven,
# rather than controlled by the certified regional adapter. Bring the real
# disposable player to a signed, already-live approach checkpoint and let
# their original process/install path hydrate the owner.
func _ordinary_region_arrival(main:Node,package:RefCounted,owner:Node3D)->bool:
	if not SELECT.guarded_selected_profile() or not is_instance_valid(owner):return false
	var tree=main.get_tree();var actor=main.player(1).pet
	if not owner.is_resident():
		var chosen:Node
		var best:=INF
		var script=owner.get_script()
		for fire in main.level.campfires:
			if not _signed_fire(package,fire):continue
			var at:Vector3=fire.seat_pads[0]
			if not script.point_near(at):continue
			var distance:float=actor.global_position.distance_squared_to(at)
			if distance<best:chosen=fire;best=distance
		if not is_instance_valid(chosen) or not await _normal_arrival(main,package,actor,chosen):return false
		var deadline=Time.get_ticks_msec()+30000
		while (not owner.is_resident() or owner._building) and Time.get_ticks_msec()<deadline:await tree.physics_frame
	var sites:Array=["east_terraces","glacier_overlook"] if owner==main.level.farm else ["cloud_dock","medusa_shrine"]
	var actual:Dictionary={}
	for fire in main.level.campfires:
		var id=fire.get_meta("checkpoint_site","")
		if id in sites and _signed_fire(package,fire):actual[id]=true
	var ok:bool=owner.is_resident() and not owner._building and actual.size()==sites.size()
	evidence.record("SHIPPED_PHYSICAL_ORDINARY_REGION "+String(owner.name)+" ready="+str(ok)+" signed_sites="+str(actual.keys()))
	return ok

func _typed_region_cache_roots(main:Node,pieces:Dictionary,package:RefCounted):
	var roots:Array=[];var admitted:Array=[]
	_visit(main.level,roots,admitted)
	var signed:Dictionary=package._gate._manifest.get("regions",{})
	var expected:Array=["bog","dock","farm","jade","lantern","stump"]
	var names:Array=signed.keys();names.sort()
	check(names==expected,"actual sealed six Works region inventory")
	for region in signed:
		var piece=load(pieces[region])
		var matches=roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		check(matches.size()==1 and matches[0].has_meta("region_cache_geometry") and matches[0].has_meta("region_cache_scatter"),"actual registered exact geometry/scatter "+region)
	check(admitted.size()==signed.size(),"only the six approved live Works roots admitted")
	# These two analytic authored regions intentionally are not sealed Works
	# packs. Require original attached root/native body and actual signed pad
	# at each authored route, not imaginary cache metadata.
	for route in [["pass","WestPassTurnoutFire","west_pass"],["canyon","IceCanyonApproachFire","ice_canyon"]]:
		var piece=load(pieces[route[0]])
		var matches=roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		var fire=main.level.find_child(route[1],true,false)
		var ready:bool=matches.size()==1 and not matches[0].has_meta("region_cache_geometry") and not matches[0].has_meta("region_cache_scatter") and _signed_fire(package,fire) and fire.get_meta("checkpoint_site","")==route[2]
		var body=matches[0].get_node_or_null("Ground") if matches.size()==1 else null
		ready=ready and is_instance_valid(body) and body is PhysicsBody3D and body.is_inside_tree() and PhysicsServer3D.body_get_space(body.get_rid())==main.level.get_world_3d().space and PhysicsServer3D.body_get_shape_count(body.get_rid())>0
		var arrived:=false
		if ready:arrived=await _normal_arrival(main,package,main.player(1).pet,fire)
		var ray_hit:Dictionary={}
		if arrived:
			await main.get_tree().physics_frame
			var at:Vector3=fire.seat_pads[0]
			var exclusions:Array[RID]=[main.player(1).pet.get_rid()]
			ray_hit=main.world_stream_host._native_floor_at(main.level.get_world_3d().direct_space_state,at-Vector3.UP,1.,exclusions)
		evidence.record("SHIPPED_PHYSICAL_ORIGINAL_REGION "+route[0]+" body="+str(body)+" floor="+str(ray_hit.get("position",Vector3.INF))+" actual="+str(main.world_stream_host._owner_name(ray_hit)))
		physical_check(ready and arrived and main.world_stream_host._floor_owner(ray_hit),"actual original non-Works route native body, signed checkpoint and normal landing "+route[0])

func _region_cache_roots(level:Node,pieces:Dictionary):
	var roots:Array=[];var admitted:Array=[]
	_visit(level,roots,admitted)
	for region in pieces:
		var piece=load(pieces[region])
		var match_=roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		check(match_.size()==1 and match_[0].has_meta("region_cache_geometry") and match_[0].has_meta("region_cache_scatter"),"actual registered exact geometry/scatter "+region)
	check(admitted.size()==pieces.size(),"only the six approved live Works roots admitted")
func run(main:Node):
	var tree=main.get_tree()
	if not SELECT.requested():
		tree.quit(1);return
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
	if gate==null or not is_instance_valid(main.level) or (physical and not SELECT.guarded_selected_profile()):
		if physical and not SELECT.guarded_selected_profile():check(false,"actual disposable selected-profile marker required")
		evidence.record("SHIPPED_CACHE_SMOKE %d/%d"%[total-bad,total]);evidence.finish();tree.quit(1);return
	var level=main.level
	if physical and is_instance_valid(package):_physical(main,package)
	elif required:physical_check(false,"no actual certified physical package")
	var pieces=CONTEXT.new().REGIONS
	var typed:bool=physical and is_instance_valid(package) and package.claims_bound_split()
	if not typed:_region_cache_roots(level,pieces)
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
		if not decoded.has(key):
			if not typed:exact_keys=false
			continue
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
	if typed:
		var inv:Dictionary=gate._manifest.get("standard_building_inventory",{})
		var live_keys:Dictionary={}
		var same:=true
		for owner in main.world_stream_host.building_owners:
			if live_keys.has(owner._key) or not deferred.has(owner._key):same=false
			live_keys[owner._key]=true
			if owner.resident():same=same and int(decoded.get(owner._key,0))==1
			else:same=same and not decoded.has(owner._key)
		for key in deferred:
			if not live_keys.has(key) and decoded.has(key):same=false
		var decoded_eager:int=decoded.size()-already_awake
		check(typed_inventory_ok(inv,building_count,verified_count,signed_keys) and deferred.size()==package._owner_rows.size() and exact_keys and same and decoded_eager>0 and decoded_eager<=expected_eager.size() and stats.hits==eager_calls and stats.misses==0 and stats.writes==0 and stats.source_ms==0.0,"all sealed standard bytes, exact actual resident owner/eager decode accounting; no source scans/writes")
		evidence.record("SHIPPED_STANDARD_BUILDINGS_COLD signed_undecoded_nonproxy="+str(expected_eager.size()-decoded_eager))
	elif not physical and gate._manifest.has("standard_building_inventory"):
		# A valid modern package may decline a physical selection. Ordinary
		# world must still decode the complete exact sealed standard inventory.
		check(typed_inventory_ok(gate._manifest.standard_building_inventory,building_count,verified_count,signed_keys) and deferred.is_empty() and expected_eager.size()==building_count and exact_keys and decoded.size()==building_count and already_awake==0 and stats.hits==eager_calls and stats.misses==0 and stats.writes==0 and stats.source_ms==0.0,"ordinary modern package exact complete signed eager building census; no source scans/writes")
	else:
		check(building_count==69 and verified_count==building_count and signed_keys.size()==69 and deferred.size()==(21 if physical else 0) and expected_eager.size()==69-deferred.size() and exact_keys and decoded.size()==expected_eager.size()+already_awake and stats.hits==eager_calls and stats.misses==0 and stats.writes==0 and stats.source_ms==0.0,"all69 signed standard payload bytes and exact actual distinct eager/stream owner decoded-key accounting; no source scans/writes")
	evidence.record("SHIPPED_STANDARD_BUILDINGS verified="+str(verified_count)+" eager_distinct="+str(decoded.size()-already_awake if typed else expected_eager.size())+" eager_cache_hits="+str(stats.hits)+" deferred_owner_keys="+str(deferred.size())+" already_awake="+str(already_awake)+" genuinely_cold="+str(deferred.size()-already_awake))
	if physical and is_instance_valid(package):
		var live_resident=main.world_stream_host.building_owners.filter(func(n):return n.resident()).size()
		physical_check(already_awake==live_resident,"decoded deferred full-key census equals actual already-native owner cohort")
		await _physical_late(main,package)
	if typed:
		physical_check(await _ordinary_region_arrival(main,package,level.farm),"actual farm ordinary proximity hydration")
		physical_check(await _ordinary_region_arrival(main,package,level.ridge),"actual ridge ordinary proximity hydration")
		await _typed_region_cache_roots(main,pieces,package)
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
			var swept:=false
			if physical and is_instance_valid(main.world_stream_host) and main.player(1)!=null:
				var host=main.world_stream_host
				for step in 180:
					if host.sweep(Vector3(at.x,y,at.y),Vector3(at.x,y,at.y),.55,1.7,main.player(1).pet):swept=true;break
					await tree.physics_frame
			var hit=space.intersect_ray(ray)
			if typed:physical_check(swept and main.world_stream_host._floor_owner(hit),"native selected terrain sweep and actual registered floor "+region+" "+str(at))
			evidence.record("SHIPPED_ROUTE_RAY "+region+" "+str(at)+" plan_y="+str(y)+" hit="+str(hit.get("position",Vector3.INF)))
			check(not hit.is_empty() and absf(hit.position.y-y)<2.5,"registered native route "+region+" "+str(at))
	var lantern=load(pieces.lantern);var jade=load(pieces.jade);var bog=load(pieces.bog)
	var lantern_rivers:=3
	var jade_rivers:=1
	if typed or gate._manifest.has("standard_building_inventory"):
		lantern_rivers=int(gate._manifest.regions.lantern.context.rivers)
		jade_rivers=int(gate._manifest.regions.jade.context.rivers)
	check(is_finite(lantern.water_y(Vector2(31,5))) and lantern._land.rivers.size()==lantern_rivers and jade._land.rivers.size()==jade_rivers and bog._land.lakes.size()==1,"live analytic river/lake topology")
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
