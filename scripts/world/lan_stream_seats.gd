extends RefCounted
## Host-only identity and physical-interest policy. Never grants LAN package
## admission: the caller's independent signed/native gate remains mandatory.
## A remote seat is a live host NetCoop-owned Pet, not a client puppet or a
## client-supplied coordinate. Source tests use real ENet ownership.
static func actor(main:Node,seat:Variant)->CharacterBody3D:
	if not is_instance_valid(main) or not main.is_inside_tree() or main.get("guest") or not is_instance_valid(seat):return null
	var slot:int=int(seat.slot)
	if slot<1 or slot>5 or seat.leaving or main.player(slot)!=seat:return null
	var pet:Variant=seat.pet
	if not pet is CharacterBody3D or not is_instance_valid(pet) or not pet.is_inside_tree() or pet.is_queued_for_deletion() or not main.is_ancestor_of(pet):return null
	if ("puppet" in pet and pet.puppet) or ("roster_dormant" in pet and pet.roster_dormant):return null
	if seat.remote:
		var net:Variant=main.get("net")
		# Same live host authority as ordinary LAN jobs, not a remote flag alone.
		if not is_instance_valid(net) or net.get_script()==null or net.get_script().resource_path!="res://scripts/net_coop.gd" or not net.quest_remote_owner(slot,pet):return null
		var connected:=false
		for peer_id in net.guests:
			if int(net.guests[peer_id].slot)==slot and net.multiplayer.get_peers().has(peer_id):connected=true;break
		if not connected:return null
	return pet

static func slot_for(main:Node,pet:CharacterBody3D)->int:
	if not is_instance_valid(pet):return 0
	for seat in main.players:
		if actor(main,seat)==pet:return int(seat.slot)
	return 0

static func assigned(main:Node,pet:CharacterBody3D)->bool:
	for seat in main.players:
		if is_instance_valid(seat) and seat.pet==pet:return true
	return false

static func row_points(points:Dictionary,pet:CharacterBody3D)->void:
	var origin:=pet.global_position
	if not origin.is_finite():return
	points[origin]=true
	for t in [1.,2.,4.]:
		var predicted:Vector3=origin+pet.velocity*float(t)
		if predicted.is_finite():points[predicted]=true

static func collect(main:Node)->Dictionary:
	var points:Dictionary={};var cameras:Dictionary={};var slots:Dictionary={}
	if not is_instance_valid(main) or main.get("guest"):return {"points":points,"cameras":cameras,"slots":slots}
	for seat in main.players:
		var pet:=actor(main,seat)
		if pet==null:continue
		slots[seat.slot]=pet.get_instance_id()
		if main.has_method("dungeon_surface_interest"):
			var source:Vector3=main.dungeon_surface_interest(int(seat.slot))
			if source.is_finite():
				points[source]=true
				continue # only exact committed physical surface, never room/camera
		row_points(points,pet)
		# Host-side remote viewports are disabled and do not represent the
		# remote machine's actual camera. No fabricated physics from cameras.
		if seat.remote:continue
		if is_instance_valid(seat.cam) and seat.cam is Node3D and seat.cam.global_position.is_finite():cameras[seat.cam.global_position]=true
		if "vp" in seat and is_instance_valid(seat.vp):
			var cam:Camera3D=seat.vp.get_camera_3d()
			if is_instance_valid(cam) and cam.global_position.is_finite():cameras[cam.global_position]=true
	return {"points":points,"cameras":cameras,"slots":slots}

## Strict complete physical-interest snapshot for a future retirement
## caller. Existing visibility/prefetch collect remains unchanged.
## During any roster/arrival/cinematic transition, retain all terrain.
## A remote seat is still verified by actor() against real host ENet.
static func retirement_snapshot(main:Node)->Dictionary:
	if not is_instance_valid(main) or not main.is_inside_tree() or main.get("guest") or not main.has_method("is_playing") or not main.is_playing() or main.get("starting") or main.get("in_cutscene"):return {}
	var transfer=main.get("_stream_remote_admission")
	var reservation=main.get("_stream_remote_reservation")
	if not transfer is Dictionary or not transfer.is_empty() or not is_instance_valid(reservation) or not reservation.has_method("has_pending") or reservation.has_pending():return {}
	if main.players.is_empty() or main.players.size()>5:return {}
	var snapshot:=collect(main)
	if snapshot.slots.size()!=main.players.size() or snapshot.points.is_empty():return {}
	var remote_count:=0
	for seat in main.players:
		var body:=actor(main,seat)
		if body==null or snapshot.slots.get(seat.slot)!=body.get_instance_id():return {}
		var p:Vector3=body.global_position
		if main.has_method("dungeon_surface_interest"):
			var source:Vector3=main.dungeon_surface_interest(int(seat.slot))
			if source.is_finite():p=source
		if not p.is_finite() or not snapshot.points.has(p):return {}
		if seat.remote:remote_count+=1
		else:
			var camera_ready:bool=is_instance_valid(seat.cam) and seat.cam is Node3D and seat.cam.global_position.is_finite() and snapshot.cameras.has(seat.cam.global_position)
			if "vp" in seat and is_instance_valid(seat.vp):
				var actual:Camera3D=seat.vp.get_camera_3d()
				camera_ready=camera_ready or (is_instance_valid(actual) and actual.global_position.is_finite() and snapshot.cameras.has(actual.global_position))
			if not camera_ready:return {}
	var net=main.get("net")
	if is_instance_valid(net) and net.mode==net.Mode.CLIENT:return {}
	if is_instance_valid(net) and net.mode==net.Mode.HOST:
		if net.get_script()==null or net.get_script().resource_path!="res://scripts/net_coop.gd" or not is_instance_valid(net.peer) or net.guests.size()!=remote_count or net.multiplayer.get_peers().size()!=remote_count:return {}
	elif remote_count!=0:return {}
	return snapshot