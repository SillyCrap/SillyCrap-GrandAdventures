extends RefCounted
## Experimental guest-local geometry and presentation only. No Main/Net/Pet
## production caller. Never writes the host's target, movement/input, save,
## rewards or world authority. A future authenticated snapshot presentation
## hook needs the independent LAN package certificate before deployment.
const OPT_IN:="--experimental-lan-guest-presentation"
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

func setup(main:Node3D,runtimes:Array,buildings:Array=[],caves:Array=[])->bool:
	if is_instance_valid(_main) or OS.has_feature("template") or OPT_IN not in OS.get_cmdline_user_args() or not is_instance_valid(main) or not main.is_inside_tree() or runtimes.is_empty():return false
	for rt in runtimes:
		if not _owner(main,rt,"res://scripts/land/baked_stream_runtime.gd") or rt._auto_interest:return false
	for owner in buildings:
		if not _owner(main,owner,"res://scripts/world/building_stream_owner.gd"):return false
	for cave in caves:
		if not _owner(main,cave,"res://scripts/world/queen_cave_stream_owner.gd"):return false
	_main=main;_runtimes.assign(runtimes);_buildings.assign(buildings);_caves.assign(caves)
	return true

func _owner(main:Node,owner:Variant,script_path:String)->bool:
	return is_instance_valid(owner) and owner is Node3D and owner.is_inside_tree() and not owner.is_queued_for_deletion() and main.is_ancestor_of(owner) and owner.get_script()!=null and owner.get_script().resource_path==script_path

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

func _request(pet:CharacterBody3D)->bool:
	var at:=_target
	var from:Vector3=pet.global_position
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
	var cameras:=_cameras();_keys.clear();var ready:=true
	var now:=Time.get_ticks_msec()
	var submit:=now>=_next_broad_ms or not _broad_target.is_finite() or _broad_target.distance_to(at)>=MAX_INTERPOLATION
	if submit:
		_broad_target=at;_next_broad_ms=now+BROAD_INTEREST_MS;broad_submissions+=1
		_requested={"points":points.duplicate(),"cameras":cameras.duplicate()}
	for rt in _runtimes:
		if not _owner(_main,rt,"res://scripts/land/baked_stream_runtime.gd"):return false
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
	return {"snapshot":_snapshot,"target":_target,"keys":_keys.duplicate(true),"request":_requested.duplicate(true),"waits":waits,"frames":frames,"broad_submissions":broad_submissions,"camera_rebases":camera_rebases}
