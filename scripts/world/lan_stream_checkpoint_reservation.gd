extends RefCounted
## Pending remote checkpoint admission for a verified host session.
## Never author a destination from a client point or atlas guess. Bind a
## reservation to the living host ENet session, exact numbered seat and
## currently registered Game checkpoint pad. Admission requires native floor.
const SEATS=preload("res://scripts/world/lan_stream_seats.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
const EDGE=preload("res://scripts/upper_route_checkpoints.gd")
const MODE_SCOPE=preload("res://scripts/world/stream_mode_scope.gd")
const REGION=preload("res://scripts/world/lan_region_admission.gd")
const OPT_IN:="--experimental-world-stream-host"
var _pending:Dictionary={}

func _connected(main:Node,peer_id:int,slot:int)->bool:
	var net:Variant=main.get("net")
	if main.get("guest") or peer_id<=1 or slot<2 or slot>5 or not is_instance_valid(net) or net.get_script().resource_path!="res://scripts/net_coop.gd" or net.mode!=net.Mode.HOST or not is_instance_valid(net.peer) or not net.multiplayer.get_peers().has(peer_id):return false
	if net.guests.has(peer_id) and int(net.guests[peer_id].slot)!=slot:return false
	for id in net.guests:
		if id!=peer_id and int(net.guests[id].slot)==slot:return false
	var seat:Variant=main.player(slot)
	return seat==null or (net.guests.has(peer_id) and seat.remote and SEATS.actor(main,seat)!=null)

func _registered(main:Node,slot:int)->Dictionary:
	var game=main.get_tree().root.get_node_or_null("Game")
	if not is_instance_valid(game):return {}
	var center:Vector3=game.checkpoint_for(slot)
	if not center.is_finite():return {}
	var key:=Vector3i((center*10.).round());var rows:Dictionary=game.get("_checkpoint_site_pads")
	if not rows.has(key) or rows[key].size()!=5:return {}
	var at:Vector3=rows[key][slot-1]
	if not at.is_finite() or not at.is_equal_approx(game.checkpoint_spawn_for(slot)):return {}
	return {"center":center,"key":key,"at":at}

func reserve(host:Node,peer_id:int,slot:int)->bool:
	# Signed exact host roster count required in compiled builds.
	# The source flag is confined to native QA.
	if not is_instance_valid(host) or not host.admitted or not host.is_inside_tree():return false
	var main:Node=host.get_parent()
	var roster:Array=main.players.map(func(pl):return pl.slot)
	for pending in _pending.values():
		if not roster.has(pending.slot):roster.append(pending.slot)
	if not roster.has(slot):roster.append(slot)
	roster.sort()
	var contiguous:=true
	for i in roster.size():contiguous=contiguous and roster[i]==i+1
	var locals:int=main.players.filter(func(pl):return not pl.remote and not pl.leaving).size()
	var certified:bool=contiguous and locals==host.selected_decision.get("seats",[]).size() and is_instance_valid(host.verified_package) and host.verified_package.permits_lan_host_roster(locals,roster.size())
	if not certified and (OS.has_feature("template") or OPT_IN not in OS.get_cmdline_user_args()):return false
	var exact_registry:Dictionary={}
	if certified:exact_registry=host.verified_package.registry()
	elif main.get_script().resource_path=="res://scripts/main.gd":
		# Real full Main native QA must exercise the same exact source role
		# pair and registered owner, not accept the raw draft as signed.
		if not contiguous or locals!=host.selected_decision.get("seats",[]).size() or not MODE_SCOPE.permits_lan_host_roster(main.world_stream_selection.get("certificate",{}),locals,roster.size()):return false
		exact_registry=main.world_stream_selection.get("registry",{})
	if not _connected(main,peer_id,slot):return false
	for id in _pending:
		if id!=peer_id and int(_pending[id].slot)==slot:return false
	var row:=_registered(main,slot)
	if not exact_registry.is_empty():
		var center:Vector3=main.get_tree().root.get_node("Game").checkpoint_for(slot)
		var key:=Vector3i((center*10.).round());var registry:Dictionary=exact_registry
		if not registry.pads.has(key) or not registry.owners.has(key):return false
		var at:Vector3=registry.pads[key][slot-1]
		if not row.is_empty() and not at.is_equal_approx(row.at):return false
		row={"center":center,"key":key,"at":at,"owner":registry.owners[key][slot-1]}
	if row.is_empty():return false
	row["slot"]=slot;row["session"]=main.net.peer;row["keys"]={}
	_pending[peer_id]=row
	_request(host,row)
	return true

func _request(host:Node,row:Dictionary)->bool:
	var at:Vector3=row.at
	var box:=AABB(at-Vector3(.65,1.45,.65),Vector3(1.30,4.0,1.30))
	var ready:=REGION.request(host.get_parent(),at,true)
	for rt in host.runtimes:
		var keys:=PackedStringArray()
		for key in rt.interested(at,1.):
			if rt.bounds(key).grow(.10).intersects(box):keys.append(key)
		row.keys[rt.get_instance_id()]=keys
		rt.request_cell_keys(keys)
		for key in keys:
			if rt.state(key)!=CELL.CellState.READY:ready=false
		if is_instance_valid(rt.scatter_stream) and not rt.scatter_stream.sweep_ready(box):ready=false
	for owner in host.building_owners:
		if owner._local_bounds.grow(.35).intersects(owner.global_transform.affine_inverse()*box) and not owner.request_registration_bounds(box,true):ready=false
	for cave in host.cave_owners:
		if not cave.request_point(at,true):ready=false
	return ready

func ready(host:Node,peer_id:int)->bool:
	if not _pending.has(peer_id) or not is_instance_valid(host) or not host.admitted:return false
	var row:Dictionary=_pending[peer_id];var main:Node=host.get_parent()
	if not _connected(main,peer_id,row.slot) or main.net.peer!=row.session:
		_pending.erase(peer_id);return false
	var current:=_registered(main,row.slot)
	if current.is_empty():
		_request(host,row);return false
	if current.key!=row.key or not current.at.is_equal_approx(row.at):
		_pending.erase(peer_id);return false
	if not _request(host,row):return false
	var at:Vector3=row.at;var exclusions:Array[RID]=[]
	var seat:Variant=main.player(row.slot)
	if seat!=null and SEATS.actor(main,seat)!=null:exclusions.append(seat.pet.get_rid())
	# Do not release or spawn into the live footprint of another seat.
	for pl in main.players:
		if pl==seat:continue
		var pet:=SEATS.actor(main,pl)
		if pet!=null and absf(pet.global_position.y-at.y)<1.8 and Vector2(pet.global_position.x-at.x,pet.global_position.z-at.z).length()<1.15:return false
	if not host.sweep(at,at+Vector3.DOWN*1.35,.55,1.7):return false
	var space:PhysicsDirectSpaceState3D=main.get_world_3d().direct_space_state
	var hit:Dictionary=host._native_floor_at(space,at-Vector3.UP,1.,exclusions)
	if row.has("owner") and host._owner_name(hit)!=row.owner:
		if not load("res://scripts/world/bound_lan_region_qa.gd").connected(main) or not host._selected_owner_matches(hit,row.owner):return false
	if not host._floor_owner(hit) or hit.normal.y<.81 or absf(at.y-hit.position.y-1.)>.035 or not host._native_standing_clear(space,hit.position,exclusions):return false
	for edge:Vector2 in EDGE.EDGE_SAMPLES:
		var foot:Dictionary=host._native_floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25,exclusions)
		if not host._floor_owner(foot) or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return false
	return host._native_full_body_lands(space,at,exclusions)

func destination(peer_id:int)->Vector3:
	return _pending[peer_id].at if _pending.has(peer_id) else Vector3.INF

## Copy the exact living reservation identity for the post-join native
## transform handoff; never accept a client-provided destination.
func arrival_receipt(peer_id:int)->Dictionary:
	if not _pending.has(peer_id):return {}
	var row:Dictionary=_pending[peer_id]
	return {"slot":row.slot,"center":row.center,"at":row.at,"owner":row.get("owner",""),"session":row.session}

func pins(peer_id:int)->Dictionary:
	return _pending[peer_id].keys.duplicate(true) if _pending.has(peer_id) else {}

func release(peer_id:int)->void:
	# Requests and already published native cells are monotone; cancelling a
	# pending join cannot evict an occupied route, ride, escort or quest cell.
	_pending.erase(peer_id)

## No eviction while an authentic remote destination is being certified.
func has_pending()->bool:return not _pending.is_empty()