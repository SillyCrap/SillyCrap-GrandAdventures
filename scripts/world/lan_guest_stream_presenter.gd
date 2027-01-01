extends RefCounted
## Authenticated guest-local native geometry and presentation only.
## Actual NetCoop / Pet startup hook for signed, admitted LAN guest mode;
## no movement/input/save/reward/world authority. Explicit source QA uses
## the source flag and cannot confer compiled package authority.
const OPT_IN:="--experimental-lan-guest-presentation"
const REGION=preload("res://scripts/world/lan_region_admission.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
const BROAD_INTEREST_MS:=150
const MAX_INTERPOLATION:=6.0 # Pet._puppet_step original snap threshold
var _main:Node3D
var _runtimes:Array[Node3D]=[]
var _buildings:Array[Node3D]=[]
var _caves:Array[Node3D]=[]
var _session:MultiplayerPeer
var _actor_id:=0
var _snapshot:=0
var _target:=Vector3.INF
var _keys:Dictionary={}
var _requested:Dictionary={}
var waits:=0
var frames:=0
var broad_submissions:=0
var camera_rebases:=0
var _next_broad_ms:=0
var _broad_target:=Vector3.INF

func setup(main:Node3D,runtimes:Array,buildings:Array=[],caves:Array=[],permit=null)->bool:
	var certified:bool=is_instance_valid(permit) and permit.is_verified_for_stream() and permit.permits_mode("lan_guest",1)
	if is_instance_valid(_main) or (not certified and (OS.has_feature("template") or OPT_IN not in OS.get_cmdline_user_args())) or not is_instance_valid(main) or not main.is_inside_tree() or runtimes.is_empty():return false
	for rt in runtimes:
		if not _terrain_owner(main,rt) or rt._auto_interest:return false
	for owner in buildings:
		if not _owner(main,owner,"res://scripts/world/building_stream_owner.gd"):return false
	for cave in caves:
		if not _owner(main,cave,"res://scripts/world/queen_cave_stream_owner.gd"):return false
	_main=main;_runtimes.assign(runtimes);_buildings.assign(buildings);_caves.assign(caves)
	return true

func _owner(main:Node,owner:Variant,script_path:String)->bool:
	return is_instance_valid(owner) and owner is Node3D and owner.is_inside_tree() and not owner.is_queued_for_deletion() and main.is_ancestor_of(owner) and owner.get_script()!=null and owner.get_script().resource_path==script_path

func _terrain_owner(main:Node,owner:Variant)->bool:
	if _owner(main,owner,"res://scripts/land/baked_stream_runtime.gd"):return true
	return _owner(main,owner,"res://scripts/land/bound_baked_runtime.gd") and load("res://scripts/world/bound_lan_region_qa.gd").terrain(main,owner)

## On actual regional admission, inherit only the current already-verified
## host census, never accept a caller-supplied building or cave array.
func refresh_native_owners(main:Node,host:Node,permit:RefCounted)->bool:
	if not OS.has_feature("template") or main!=_main or not is_instance_valid(host) or host!=main.world_stream_host or not host.admitted or permit==null or host.verified_package!=permit or not permit.claims_bound_split() or not permit.permits_mode("lan_guest",1):return false
	for owner in host.building_owners:
		if not _owner(main,owner,"res://scripts/world/building_stream_owner.gd"):return false
	for cave in host.cave_owners:
		if not _owner(main,cave,"res://scripts/world/queen_cave_stream_owner.gd"):return false
	_buildings.assign(host.building_owners);_caves.assign(host.cave_owners)
	return true

func _guest_pet()->CharacterBody3D:
	if not is_instance_valid(_main) or not _main.is_inside_tree() or not _main.get("guest"):return null
	var net:Variant=_main.get("net")
	if not is_instance_valid(net) or net.get_script()==null or net.get_script().resource_path!="res://scripts/net_coop.gd" or not net.is_guest() or not is_instance_valid(net.peer) or net.my_slot<2 or net.my_slot>5 or not net.multiplayer.get_peers().has(1):return null
	var seat:Variant=_main.player(1)
	if not is_instance_valid(seat) or seat.remote or seat.leaving:return null
	var pet:Variant=seat.pet
	if not pet is CharacterBody3D or not is_instance_valid(pet) or not pet.is_inside_tree() or pet.is_queued_for_deletion() or not _main.is_ancestor_of(pet) or not pet.puppet or pet.roster_dormant or pet.char_name!=net.my_pet_name:return null
	# Bubble transitions and death state have their own authority/pose path;
	# this adapter never promotes those gameplay packets into terrain leases.
	if pet.bubble_visit or pet.death_active:return null
	if _session!=net.peer or _actor_id!=pet.get_instance_id() or int(net.snapshots)<_snapshot:
		_session=net.peer;_actor_id=pet.get_instance_id();_snapshot=0;_target=Vector3.INF;_keys.clear();_requested.clear();_next_broad_ms=0;_broad_target=Vector3.INF
	if int(net.snapshots)<=0 or not pet.net_pos.is_finite():return null
	# The original authority-only NetCoop._snapshot is the ordinary writer
	# of net_pos. Do not accept a local changed target without a new packet.
	if int(net.snapshots)>_snapshot:
		_snapshot=int(net.snapshots);_target=pet.net_pos
	elif not _target.is_equal_approx(pet.net_pos):return null
	return pet

func _cameras()->Array:
	var result:Array=[];var seat:Variant=_main.player(1)
	if is_instance_valid(seat.cam) and seat.cam is Node3D and seat.cam.global_position.is_finite():result.append(seat.cam.global_position)
	if "vp" in seat and is_instance_valid(seat.vp):
		var cam:Camera3D=seat.vp.get_camera_3d()
		if is_instance_valid(cam) and cam.global_position.is_finite() and not result.has(cam.global_position):result.append(cam.global_position)
	return result

func _camera_for(pet:CharacterBody3D)->Node3D:
	var seat:Variant=_main.player(1);var controller:Variant=seat.cam
	if not is_instance_valid(controller) or not controller is Node3D or not controller.is_inside_tree() or controller.get_script()==null or controller.get_script().resource_path!="res://scripts/pet_camera.gd" or controller.target!=pet or not is_instance_valid(controller.cam):return null
	return controller

func _request(pet:CharacterBody3D,returning:=false)->bool:
	var at:=_target
	var from:Vector3=at if returning else pet.global_position
	if not from.is_finite():from=at
	var continuous:=from.distance_to(at)<MAX_INTERPOLATION
	# For an authoritative long teleport request only destination and current
	# view. Do not generate a corridor across uninterested cities/elevations.
	var box:=AABB(at-Vector3(.65,1.45,.65),Vector3(1.30,4.0,1.30))
	if continuous:box=box.merge(AABB(from-Vector3(.65,1.45,.65),Vector3(1.30,4.0,1.30)))
	# A destination-local eye envelope keeps the actual camera collision
	# sweep out of missing nearby cells on a presentation cut. This does
	# not establish player floor or movement authority.
	var controller:=_camera_for(pet)
	if is_instance_valid(controller):
		var radius:=clampf(controller.distance+absf(controller.side)+.75,1.,9.)
		var height:=clampf(controller.pivot_h+controller.distance+.75,2.,10.)
		box=box.merge(AABB(at-Vector3(radius,.75,radius),Vector3(radius*2.,height+1.5,radius*2.)))
	var points:Array=[at]
	if not from.is_equal_approx(at):points.append(from)
	var cameras:Array=[] if returning else _cameras();_keys.clear();var ready:=REGION.request(_main,at,true)
	var now:=Time.get_ticks_msec()
	var submit:=now>=_next_broad_ms or not _broad_target.is_finite() or _broad_target.distance_to(at)>=MAX_INTERPOLATION
	if submit:
		_broad_target=at;_next_broad_ms=now+BROAD_INTEREST_MS;broad_submissions+=1
		_requested={"points":points.duplicate(),"cameras":cameras.duplicate()}
	for rt in _runtimes:
		if not _terrain_owner(_main,rt):return false
		if submit:rt.request_points(points,cameras)
		var keys:=PackedStringArray();var center:=box.get_center();var reach:=Vector2(box.size.x,box.size.z).length()*.5
		for key in rt.interested(center,reach):
			if rt.bounds(key).grow(.10).intersects(box):keys.append(key)
		_keys[rt.get_instance_id()]=keys
		rt.request_cell_keys(keys)
		for key in keys:
			if rt.state(key)!=CELL.CellState.READY:ready=false
		if is_instance_valid(rt.scatter_stream) and not rt.scatter_stream.sweep_ready(box):ready=false
	for owner in _buildings:
		if not _owner(_main,owner,"res://scripts/world/building_stream_owner.gd"):return false
		if owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box) and not owner.request_registration_bounds(box,true):ready=false
	for cave in _caves:
		if not _owner(_main,cave,"res://scripts/world/queen_cave_stream_owner.gd"):return false
		if not cave.request_point(at,true):ready=false
		if continuous and not cave.gate_swept_bounds(_main.net.my_slot,box,true):ready=false
	return ready

func present(dt:float)->bool:
	# Legacy isolated prototype only; bound network path uses the actual
	# Pet physics hook and per-actor authenticated row instead.
	if _network!=null:return false
	var pet:=_guest_pet()
	if pet==null or not is_finite(dt) or dt<0. or dt>.25:return false
	if not _request(pet):waits+=1;return false
	# Recheck identity and latest packet before allowing the original visual
	# interpolation. No physics solver, input, gameplay or net_pos writes.
	if _guest_pet()!=pet:return false
	var before:=pet.global_position
	pet.call("_puppet_step",dt)
	if before.distance_to(pet.global_position)>=MAX_INTERPOLATION:
		var controller:=_camera_for(pet)
		if is_instance_valid(controller):controller.snap();camera_rebases+=1
	frames+=1;return true

func diagnostic()->Dictionary:
	return {"snapshot":_snapshot,"target":_target,"keys":_keys.duplicate(true),"request":_requested.duplicate(true),"waits":waits,"frames":frames,"broad_submissions":broad_submissions,"camera_rebases":camera_rebases,"accepted_rows":accepted_rows,"rejected_packets":rejected_packets,"latest_revision":_latest_revision,"ordinary_steps":ordinary_steps,"death_steps":death_steps,"bubble_steps":bubble_steps,"pending_bubble_return":not _bubble_return.is_empty()}

## Actual per-row integration (source experiment only). The network object
## and RPC sender are verified at the receive boundary, not inferred from
## arbitrary local writes or the global packet counter.
const META:=&"experimental_lan_guest_presenter"
var _network:WeakRef
var _rows:Dictionary={}
var _packet_revision:=0
var _latest_revision:=0
var _bubble_return:Dictionary={}
var rejected_packets:=0
var accepted_rows:=0
var ordinary_steps:=0
var death_steps:=0
var bubble_steps:=0

func bind_network(net:Node)->bool:
	if _network!=null or not is_instance_valid(_main) or not is_instance_valid(net) or net!=_main.get("net") or net.get_script()==null or net.get_script().resource_path!="res://scripts/net_coop.gd" or net.mode!=net.Mode.OFF:return false
	_network=weakref(net)
	return true

func _live(net:Node)->bool:
	return _network!=null and _network.get_ref()==net and is_instance_valid(_main) and _main.get("guest") and net.is_guest() and is_instance_valid(net.peer) and net.my_slot>=2 and net.my_slot<=5 and net.multiplayer.get_peers().has(1)

func _auth(net:Node)->bool:
	return _live(net) and net.multiplayer.get_remote_sender_id()==1

func _actor_ok(p:Variant)->bool:
	return is_instance_valid(p) and p is CharacterBody3D and p.is_inside_tree() and not p.is_queued_for_deletion() and _main.is_ancestor_of(p) and p.get_script()!=null and p.get_script().resource_path=="res://scripts/pet.gd" and p.puppet and not p.roster_dormant

func _local(p:CharacterBody3D)->bool:
	var seat:Variant=_main.player(1);var net:Variant=_network.get_ref()
	return is_instance_valid(seat) and not seat.remote and not seat.leaving and seat.pet==p and p.char_name==net.my_pet_name

func _remember(p:CharacterBody3D)->Dictionary:
	var id:=p.get_instance_id()
	if not _rows.has(id):
		_rows[id]={"pet":weakref(p),"revision":0,"target":Vector3.INF,"presented":false,"hidden":false,"was_visible":true,"ready_revision":0,"death":[],"pose":{}}
	p.set_meta(META,self)
	return _rows[id]

func _hide(p:CharacterBody3D,r:Dictionary)->void:
	if r.hidden or not is_instance_valid(p.model_root):return
	r.was_visible=p.model_root.visible;r.hidden=true;p.model_root.hide()

func _show(p:CharacterBody3D,r:Dictionary)->void:
	if not r.hidden:return
	if is_instance_valid(p.model_root):p.model_root.visible=bool(r.was_visible)
	r.hidden=false

func reset_session()->void:
	for r in _rows.values():
		var p:Variant=r.pet.get_ref()
		if not is_instance_valid(p):continue
		_show(p,r)
		if p.has_meta(META) and p.get_meta(META)==self:p.remove_meta(META)
	_rows.clear();_session=null;_actor_id=0;_snapshot=0;_target=Vector3.INF;_packet_revision=0;_latest_revision=0;_bubble_return.clear();_keys.clear();_requested.clear();_next_broad_ms=0;_broad_target=Vector3.INF

func welcome(net:Node,prior_id:int,prior_at:Vector3)->bool:
	if not _auth(net):return false
	if _session!=net.peer:reset_session();_session=net.peer
	for p in _main.all_pets():
		if not _actor_ok(p):continue
		var r:=_remember(p)
		if _local(p):
			# A freshly selected local actor can hold the old PRESENTED pose,
			# not jump to its unverified new network destination. If there is
			# no previous local pose, keep it visually hidden until ready.
			if prior_at.is_finite():
				if p.get_instance_id()!=prior_id:p.global_position=prior_at
				r.presented=true;_show(p,r)
				var controller:=_camera_for(p)
				if is_instance_valid(controller):controller.snap()
			elif not r.presented:_hide(p,r)
		else:
			if not r.presented:_hide(p,r)
	return true

func valid_wire_row(row:Variant)->bool:
	return row is Array and row.size()>=6 and row[0] is String and not row[0].is_empty() and row[1] is Vector3 and row[1].is_finite() and (row[2] is float or row[2] is int) and is_finite(float(row[2])) and row[3] is String and row[4] is bool and row[5] is String

func begin_packet(net:Node,revision:int)->bool:
	if not _auth(net) or _session!=net.peer or revision!=int(net.snapshots)+1 or revision<=_latest_revision:
		rejected_packets+=1;return false
	_packet_revision=revision
	return true

func accept_row(net:Node,p:CharacterBody3D,row:Array,revision:int,spawned:bool)->bool:
	if not _auth(net) or _session!=net.peer or revision!=_packet_revision or revision!=int(net.snapshots) or not _actor_ok(p) or not valid_wire_row(row) or p.char_name!=row[0] or not p.net_pos.is_equal_approx(row[1]):return false
	var r:=_remember(p)
	if int(r.revision)==revision:return false # duplicate actor row
	r.revision=revision;r.target=row[1];r.ready_revision=0;r.death=[]
	r.injury=row[14].duplicate() if row.size()>14 and row[14] is Array else [0,0,0.0]
	if row.size()>9 and row[9] is Array and row[9].size()>=2 and row[9][0] is int and row[9][1] is bool:r.death=row[9].duplicate(true)
	if not r.pose.is_empty() and (r.death.is_empty() or not bool(r.death[1]) or int(r.pose.serial)!=int(r.death[0])):r.pose.clear()
	if spawned or not r.presented:_hide(p,r)
	accepted_rows+=1
	return true

func finish_packet(net:Node,revision:int)->void:
	if not _auth(net) or _session!=net.peer or revision!=_packet_revision:return
	_latest_revision=revision;_packet_revision=0
	for id in _rows.keys():
		var r:Dictionary=_rows[id];var p:Variant=r.pet.get_ref()
		if not is_instance_valid(p):_rows.erase(id);continue
		if r.revision!=revision and not _local(p):_hide(p,r)

func _row(p:CharacterBody3D)->Dictionary:
	if not _actor_ok(p) or _network==null:return {}
	var net:Variant=_network.get_ref()
	if not is_instance_valid(net) or not _live(net) or net.peer!=_session or _packet_revision!=0 or not _rows.has(p.get_instance_id()):return {}
	var r:Dictionary=_rows[p.get_instance_id()]
	if r.pet.get_ref()!=p or int(r.revision)<=0 or int(r.revision)!=_latest_revision or not p.net_pos.is_equal_approx(r.target):return {}
	return r

func _bubble_visit(p:CharacterBody3D)->bool:
	var b:Variant=_main.get("bubble_world")
	return _local(p) and is_instance_valid(b) and p.bubble_visit==b and not b.guest_visit.is_empty() and b.guest_visit.get("pet")==p

func _remote_ready(p:CharacterBody3D,at:Vector3)->bool:
	var local:Variant=_main.player(1)
	if not is_instance_valid(local) or not is_instance_valid(local.pet):return false
	var focus:Vector3=local.pet.global_position
	if not focus.is_finite() or absf(at.y-focus.y)>40. or Vector2(at.x-focus.x,at.z-focus.z).length()>72.:return false
	# Never submit distant party points. A nearby other puppet may be
	# presented only in local geometry already published for this view.
	if load("res://scripts/world/bound_lan_region_qa.gd").selected(_main) and not load("res://scripts/world/bound_lan_region_qa.gd").target(_main,at,false):return false
	var box:=AABB(at-Vector3(.65,1.45,.65),Vector3(1.30,4.0,1.30))
	if p.global_position.distance_to(at)<MAX_INTERPOLATION:box=box.merge(AABB(p.global_position-Vector3(.65,1.45,.65),Vector3(1.30,4.0,1.30)))
	for rt in _runtimes:
		if not _terrain_owner(_main,rt):return false
		var center:=box.get_center();var reach:=Vector2(box.size.x,box.size.z).length()*.5
		for key in rt.interested(center,reach):
			if rt.bounds(key).grow(.10).intersects(box) and rt.state(key)!=CELL.CellState.READY:return false
		if is_instance_valid(rt.scatter_stream) and not rt.scatter_stream.sweep_ready(box):return false
	for owner in _buildings:
		if not _owner(_main,owner,"res://scripts/world/building_stream_owner.gd"):return false
		if owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box) and not owner.resident():return false
	for cave in _caves:
		if not _owner(_main,cave,"res://scripts/world/queen_cave_stream_owner.gd"):return false
		if cave._touches(box,cave._guards) and cave.state!=cave.State.READY:return false
	return true

func _apply_death(p:CharacterBody3D,r:Dictionary)->void:
	var death:Array=r.death
	if death.is_empty():
		if p.has_method("apply_network_injury_event"):p.apply_network_injury_event(r.get("injury",[0,0,0.0]))
		return
	# Death return may set global_position directly and emit camera rebase.
	# This is deliberately invoked only AFTER the exact target is ready.
	var before:bool=p.death_active
	p.apply_network_death_state(int(death[0]),bool(death[1]))
	if p.has_method("apply_network_injury_event"):p.apply_network_injury_event(r.get("injury",[0,0,0.0]))
	if before or p.death_active:death_steps+=1
	if death.size()==7 and bool(death[1]) and death[3] is Vector3 and death[3].is_finite() and death[3].distance_to(r.target)<MAX_INTERPOLATION and death[4] is Vector3 and death[6] is Vector3:
		p.apply_network_death_impact(int(death[0]),str(death[2]),death[3],death[4],int(death[5]),death[6])

## Host sends snapshot and articulated pose in the same network tick.
## Native presentation may not have run yet. Keep only the latest matching
## serial/stamp; never publish it into a missing or unrelated world.
func accept_death_pose(net:Node,p:CharacterBody3D,serial:int,stamp:int,data:PackedByteArray)->bool:
	if not _auth(net) or data.is_empty() or data.size()>1200 or stamp<0:return false
	var r:=_row(p)
	if r.is_empty() or r.death.is_empty() or not bool(r.death[1]) or int(r.death[0])!=serial:return false
	if stamp<=int(p._net_death_stamp) or (not r.pose.is_empty() and stamp<=int(r.pose.stamp)):return false
	r.pose={"serial":serial,"stamp":stamp,"data":data}
	if int(r.ready_revision)==_latest_revision and r.presented:_publish_death_pose(p,r)
	return true
func _publish_death_pose(p:CharacterBody3D,r:Dictionary)->void:
	if r.pose.is_empty() or not p.death_active:return
	var row:Dictionary=r.pose.duplicate();r.pose.clear()
	p.apply_network_death_pose(int(row.serial),int(row.stamp),row.data)

func present_actor(p:CharacterBody3D,dt:float)->bool:
	if not is_finite(dt) or dt<0. or dt>.25:return false
	var r:=_row(p)
	if r.is_empty():
		if _actor_ok(p) and _rows.has(p.get_instance_id()) and not _local(p):_hide(p,_rows[p.get_instance_id()])
		return false
	var local:=_local(p)
	if _bubble_visit(p):
		# The real guest bubble scene is a separate visual owner. Do not
		# send its sky coordinates into the mountain cell scheduler.
		if not _bubble_return.is_empty():return false
		_apply_death(p,r);_publish_death_pose(p,r);_show(p,r);p.call("_puppet_step_ordinary",dt);r.presented=true;r.ready_revision=_latest_revision;bubble_steps+=1;return true
	if p.bubble_visit:return false # no guessed owner for other dimension path
	if local:
		_target=r.target;_snapshot=int(r.revision);_actor_id=p.get_instance_id()
		if not _request(p):waits+=1;return false
	elif not _remote_ready(p,r.target):
		_hide(p,r);return false
	if _row(p).is_empty():return false
	var before:=p.global_position;var returning:bool=p.death_active and not r.death.is_empty() and not bool(r.death[1])
	_apply_death(p,r);_publish_death_pose(p,r);_show(p,r);p.call("_puppet_step_ordinary",dt);r.presented=true;r.ready_revision=_latest_revision;ordinary_steps+=1
	if local:
		if before.distance_to(p.global_position)>=MAX_INTERPOLATION:
			var controller:=_camera_for(p)
			if is_instance_valid(controller):
				if not returning:controller.snap() # original death return already rebases
				camera_rebases+=1
		frames+=1
	return true

## The original guest Garden scene is separate, but a reliable return
## directly writes the mountain pose/camera. Defer that exact original
## authored return until native guest mountain geometry is ready.
func queue_bubble_return(net:Node,slot:int,id:int,at:Vector3,facing:Vector3)->bool:
	if not _auth(net) or net.peer!=_session or slot!=net.my_slot or id<1 or not at.is_finite() or not facing.is_finite() or facing.length()>1.1:return false
	var b:Variant=_main.get("bubble_world")
	if not is_instance_valid(b) or b.guest_visit.is_empty() or int(b.guest_visit.visit_id)!=id or at.distance_to(b.guest_visit.origin)>.10:return false
	var p:Variant=b.guest_visit.pet
	if not _actor_ok(p) or not _bubble_visit(p):return false
	_bubble_return={"id":id,"at":at,"facing":facing,"pet":weakref(p),"session":net.peer}
	return true

func retry_bubble_return(net:Node)->bool:
	if _bubble_return.is_empty() or not _live(net) or net.peer!=_session or net.peer!=_bubble_return.session:return false
	var p:Variant=_bubble_return.pet.get_ref()
	if not _actor_ok(p) or not _bubble_visit(p):_bubble_return.clear();return false
	var b:Variant=_main.get("bubble_world")
	var return_at:Vector3=_bubble_return.at
	if int(b.guest_visit.visit_id)!=int(_bubble_return.id) or return_at.distance_to(b.guest_visit.origin)>.10:_bubble_return.clear();return false
	_target=_bubble_return.at
	if not _request(p,true):waits+=1;return false
	var row:=_bubble_return.duplicate();_bubble_return.clear()
	if not b.guest_exit(int(row.id),row.at,row.facing):return false
	net._bubble_seen=maxi(net._bubble_seen,int(row.id))
	if _rows.has(p.get_instance_id()):
		_rows[p.get_instance_id()].revision=0;_rows[p.get_instance_id()].ready_revision=0
	return true
