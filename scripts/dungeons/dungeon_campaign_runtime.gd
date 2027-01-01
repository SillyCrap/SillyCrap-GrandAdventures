extends Node
## Detached production candidate. No developer/preview coordinates, public
## award/teleport RPC or automatic world placement. A genuine site owner
## must supply approved catalog transforms, residency and view contracts.
const CATALOG=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const TOOLS=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")
var main:Node
var game:Node
var session:Node
var sites:Dictionary={}
var picks:Dictionary={}
var departures:Dictionary={}
var roster_reservations:Dictionary={}
var retired_bodies:Dictionary={}
var _surface_frames:Dictionary={}
var _input_frames:Dictionary={}
var _recovering:Dictionary={}
var _camera_masks:Dictionary={}
var _actor_masks:Dictionary={}
const MAX_PICK_AGE_MS:=3000

static func install(host:Node)->Node:
	# Catalog is currently EMPTY. No controller, room, process, mount, view,
	# or asset load is created until a genuine approved entry exists.
	if CATALOG.APPROVED_SITES.is_empty() or not is_instance_valid(host) or not host.is_inside_tree():return null
	if host.guest:return null
	var runtime:=load("res://scripts/dungeons/dungeon_campaign_runtime.gd").new() as Node
	runtime.name="DungeonCampaign"
	host.add_child(runtime)
	if not runtime._setup(host):
		runtime.queue_free();return null
	return runtime

func _setup(host:Node)->bool:
	main=host;game=host.get_node_or_null("/root/Game")
	if not is_instance_valid(game):return false
	session=load("res://scripts/dungeons/dungeon_session_coordinator.gd").new()
	add_child(session)
	if not session.configure(main,game,Callable(self,"_transport"),Callable(self,"_kettle"),Callable(self,"_make_encounter"),false):return false
	for pet in main.all_pets():attach_pet(pet)
	for pet in [main.stiffles,main.larry]:attach_pet(pet)
	return true

func _make_encounter()->Node:return load("res://scripts/dungeons/dungeon_enemy_encounter.gd").new()

func network_ready(id:String="")->bool:
	if main.guest:return false
	if not is_instance_valid(main.net) or main.net.mode==0:return true
	# Resident LAN uses the authenticated production room bridge.
	# A native mount can be awaiting physics while network mode changes:
	# every specific campaign registration/entry must recheck its ID.
	if not main.net.has_method("dungeon_room_replication_ready") or not main.net.dungeon_room_replication_ready():return false
	return id.is_empty() or (main.net.has_method("dungeon_lan_room_enabled") and main.net.dungeon_lan_room_enabled(id))

func attach_pet(pet:Node)->void:
	if not is_instance_valid(pet):return
	pet.dungeon_campaign=self
	var callback:=Callable(self,"_respawned").bind(pet)
	if not pet.respawned.is_connected(callback):pet.respawned.connect(callback)

## No automatic guessed registration. Surface builder owns exact approved
## markers and must furnish actual verified surface residency through all
## occupant lifetimes. view_provider supplies per-viewport actual audited
## world layer/census and complete actor geometric AABBs.
## Residency callback takes (phase:String, actor or null, point:Vector3).
## Phases mount, enter, hold, exit, unmount. Returning false fails closed.
func register_site(id:String,surface:Node3D,interior_parent:Node3D,frame_builder:Callable,residency:Callable,view_provider:Callable,shared:bool=false)->bool:
	if not POLICY.live_host(main) or not network_ready(id) or sites.has(id) or not CATALOG.scene_ready(id) or not residency.is_valid() or not view_provider.is_valid():return false
	var row:=CATALOG.approved_site(id)
	if not row.get("interior_bounds_local") is AABB:return false
	var bounds:AABB=row.interior_bounds_local
	if not bounds.is_finite() or bounds.size.x<=0. or bounds.size.y<=0. or bounds.size.z<=0.:return false
	if not is_instance_valid(surface) or not surface.is_inside_tree() or not bool(residency.call("mount",null,surface.global_position)):return false
	if not await session.mount_from_catalog(id,surface,interior_parent,frame_builder):
		residency.call("unmount",null,surface.global_position);return false
	if not network_ready(id):
		session.unmount_site(id);residency.call("unmount",null,surface.global_position);return false
	var room:Node3D=session.room_for(id)
	var entry:=room.get_node_or_null(NodePath(str(row.interior_entry_path))) as Node3D
	var exit:=room.get_node_or_null(NodePath(str(row.interior_exit_path))) as Node3D
	if entry==null or exit==null or not bounds.has_point(room.to_local(entry.global_position)) or not bounds.has_point(room.to_local(exit.global_position)):
		session.unmount_site(id);residency.call("unmount",null,surface.global_position);return false
	sites[id]={"surface":surface,"room":room,"bounds":bounds,"residency":residency,"view":view_provider,"row":row}
	if shared and not session.enable_shared_room(id):
		sites.erase(id);session.unmount_site(id);residency.call("unmount",null,surface.global_position);return false
	return true

func unmount(id:String)->bool:
	if not sites.has(id):return false
	var row:Dictionary=sites[id]
	# Session must prove there is NO active/pending visitor before any
	# actual world provider can release the surface residency lease.
	if not session.unmount_site(id):return false
	var released:bool=bool(row.residency.call("unmount",null,row.surface.global_position))
	sites.erase(id);return released

func _seat(actor:CharacterBody3D)->int:
	if not is_instance_valid(actor) or actor.puppet:return 0
	var slot:int=game.wallet_owner(actor)
	var pl=main.player(slot)
	return slot if slot>0 and pl!=null and pl.pet==actor and not pl.leaving else 0

func has_visit(slot:int)->bool:
	return not session.controller.visits.active_visit(slot).is_empty() or not session.controller.visits.pending_visit(slot).is_empty()
func has_visitors()->bool:
	for slot in range(1,6):
		if has_visit(slot):return true
	return false

func has_actor_lease(actor:CharacterBody3D)->bool:
	var slot:=_seat(actor)
	return slot>0 and has_visit(slot)

func surface_interest(slot:int)->Vector3:
	var row:Dictionary=session.controller.visits.active_visit(slot)
	if row.is_empty():row=session.controller.visits.pending_visit(slot)
	if row.is_empty() or not row.get("return_pad") is Dictionary:return Vector3.INF
	var at:Variant=row.return_pad.get("floor",Vector3.INF)
	return at if at is Vector3 and at.is_finite() else Vector3.INF

func _actual_visit(actor:CharacterBody3D)->Dictionary:
	var slot:=_seat(actor)
	if slot==0:return {}
	var row:Dictionary=session.controller.visits.active_visit(slot)
	if row.is_empty() or not sites.has(str(row.dungeon)) or session._actors.get(slot,0)!=actor.get_instance_id():return {}
	if session.controller.is_shared_mode(str(row.dungeon)) and session.controller.shared_group_key_for(slot,actor).is_empty():return {}
	return row

func _surface_marker(site:Dictionary)->Node3D:
	return site.surface.get_node_or_null(NodePath(str(site.row.surface_return_path))) as Node3D if is_instance_valid(site.surface) else null

func _keep_surface(site:Dictionary,actor:CharacterBody3D,phase:String)->bool:
	var marker:=_surface_marker(site)
	if marker==null:return false
	if not bool(site.residency.call(phase,actor,marker.global_position)):return false
	# On streamed mode surface return provider must be native and already
	# loaded; never sweep across the unoccupied intervening world.
	if is_instance_valid(main.world_stream_host) and main.world_stream_decision.get("stream",false):
		if not main.world_stream_host.sweep(marker.global_position,marker.global_position+Vector3.DOWN*.7,actor.col.shape.size.x*.5,actor.body_h,actor):return false
	return true

func route_input(actor:CharacterBody3D,inp:Dictionary)->Dictionary:
	if not bool(inp.get("interact",false)):
		# Same native idle input path; poll only once every six physics
		# frames per seat, rather than ray-checking every frame.
		if Engine.get_physics_frames()%6==0:
			var hint_slot:=_seat(actor)
			if hint_slot>0:session.publish_portal_hint(actor,hint_slot)
		return {}
	var slot:=_seat(actor)
	if slot==0:return {}
	var visit:Dictionary=session.controller.visits.active_visit(slot)
	if visit.is_empty() and not network_ready():return {} # no campaign LAN sites until full guest replication
	# An active physical portal entrance or active chamber owns its own B.
	# Actual gates are inspected by coordinator, never a guessed proximity.
	var result:Dictionary=session.route_press(actor,inp)
	if result.get("consumed",false):
		_input_frames[slot]={"physics":Engine.get_physics_frames(),"process":Engine.get_process_frames()}
	if result.get("transitioned",false):
		main._sidekicks()
		_refresh_view(slot)
	if result.get("consumed",false) and not str(result.get("reply","")).is_empty():
		var text_:String=str(result.reply)
		# Internal authored receipt names are never player-facing. Only the
		# controller's already-committed carried tool can produce this notice.
		var tool:=TOOLS.tool_for(str(visit.get("dungeon","")),text_)
		if not tool.is_empty() and game.jui_conversions.row(slot).tools.get(tool)=="carried":
			text_="Recovered "+str(TOOLS.TOOLS[tool].name)+" • Return to Doc"
		elif text_=="tool_already_acquired":text_="Technology already recovered"
		# No character names or permanent handholding.
		if not text_.ends_with("_preview") and text_!="mirror_turned" and text_!="bell_rung":
			if main.player(slot).remote:
				if is_instance_valid(main.net) and main.net.has_method("dungeon_notice"):main.net.dungeon_notice(slot,text_)
			else:main._show_local_notice(main.player(slot),text_)
	return result

## Needed by independent Game LB/H Jui action to avoid simultaneous B use.
func consumes_independent_edge(actor:CharacterBody3D)->bool:
	var slot:=_seat(actor)
	if slot==0:return false
	var row:Dictionary=_input_frames.get(slot,{})
	if int(row.get("physics",-100))==Engine.get_physics_frames() or int(row.get("process",-100))==Engine.get_process_frames():return true
	if not (Input.is_action_just_pressed("p%d_interact"%slot) or bool(actor.forced.get("interact",false))):return false
	if has_visit(slot):return true
	if not network_ready():return false
	for site in session._mounted.values():
		if POLICY.in_front(site.gate,actor,site.opening):return true
	return false

func interior_active(actor:CharacterBody3D)->bool:return not _actual_visit(actor).is_empty()

## Only actual authenticated currently mounted chamber visitor bypasses
## overworld terrain sweep, within explicit surveyed local gameplay AABB.
## None of the approved site bounds are yet authored in the empty catalog.
func interior_motion_allowed(actor:CharacterBody3D,delta:Vector3)->bool:
	var row:=_actual_visit(actor)
	var slot:=_seat(actor)
	if row.is_empty():
		# A vanished room cannot silently turn an admitted actor into an
		# ordinary mountain mover. Exact original member may recover; a
		# pending/foreign replacement remains the coordinator's transaction.
		if slot>0 and session._actors.get(slot,0)==actor.get_instance_id() and not session._needs_recovery.has(slot) and not session._pending_handoff.has(slot):session._recover(slot,actor)
		return false
	if session._needs_recovery.has(slot) or session._pending_handoff.has(slot):return false
	var site:Dictionary=sites[str(row.dungeon)]
	if not is_instance_valid(site.room) or not site.room.is_inside_tree() or not delta.is_finite():
		session._recover(slot,actor);return false
	var frame:int=Engine.get_physics_frames()
	var proof:Dictionary=_surface_frames.get(slot,{})
	if proof.get("actor",0)!=actor.get_instance_id() or int(proof.get("frame",-1))!=frame:
		if not _keep_surface(site,actor,"hold"):
			session._recover(slot,actor);return false
		_surface_frames[slot]={"actor":actor.get_instance_id(),"frame":frame}
	var at:Vector3=site.room.to_local(actor.global_position)
	var dest:Vector3=site.room.to_local(actor.global_position+delta)
	if not site.bounds.has_point(at) or not site.bounds.has_point(dest):
		session._recover(slot,actor);return false
	return true

func hazard_velocity(actor:CharacterBody3D)->Vector3:return session.hazard_velocity(actor)
func owns_fall_check(actor:CharacterBody3D)->bool:return session.owns_fall_check(actor)

func _transport(actor:CharacterBody3D,tx:Dictionary)->bool:
	var slot:=_seat(actor)
	if slot==0 or int(tx.get("actor_id",0))!=actor.get_instance_id() or not sites.has(str(tx.get("dungeon",""))):return false
	var site:Dictionary=sites[str(tx.dungeon)]
	if not is_instance_valid(site.room) or not site.room.is_inside_tree():return false
	var direction:String=str(tx.direction)
	var row:Dictionary=session.controller.visits.active_visit(slot) if direction=="hazard_recover" else session.controller.visits.pending_visit(slot)
	if row.is_empty() or row.site!=tx.site or row.dungeon!=tx.dungeon or not game.checkpoint_for(slot).is_equal_approx(tx.surface_checkpoint):return false
	if direction!="hazard_recover" and (int(row.token)!=int(tx.token) or direction!=str(row.direction) or not row.target.floor.is_equal_approx(tx.target.floor)):return false
	if direction not in ["enter","exit","hazard_recover"] or not tx.target.floor.is_finite():return false
	if direction=="enter":
		if not network_ready(str(tx.dungeon)) or not _keep_surface(site,actor,"enter") or not _view_contract(slot,site):return false
		var pl=main.player(slot)
		if pl.remote and (not is_instance_valid(main.net) or not main.net.dungeon_entry_peer_ready(slot,str(tx.dungeon))):return false
	if direction=="exit" and not _keep_surface(site,actor,"exit"):return false
	if direction!="exit" and not site.bounds.has_point(site.room.to_local(tx.target.floor)):return false
	# AFTER actual controller/policy native body fit / marker checks.
	return actor.dungeon_transport_to(tx.target.floor+Vector3.UP*.065)

func _kettle(actor:CharacterBody3D,slot:int)->void:
	if not is_instance_valid(actor) or main.player(slot)==null or main.player(slot).pet!=actor or _recovering.has(slot):return
	_recovering[slot]=true
	# Existing actual Pet.respawn handles native registered floor/stream
	# admission and emits respawned only after relocation. Lethal ragdoll
	# is allowed to finish its original _death_step instead of bypassing it.
	if not actor.death_active:actor.respawn()
	_recovering.erase(slot)

func _respawned(actor:CharacterBody3D)->void:
	var slot:=_seat(actor)
	if slot==0 or not has_visit(slot):return
	if session.confirm_kettle_recovery(slot):
		roster_reservations.erase(slot);picks.erase(slot);_surface_frames.erase(slot)
		finish_retired(slot)
		main._sidekicks();_refresh_view(slot)

## View provider is site-specific actual render-layer census, not a global
## lighting filter. Both preflight and each actual viewport update check.
func _view_data(slot:int,site:Dictionary)->Dictionary:
	var row:Variant=site.view.call(slot,site.room)
	if not row is Dictionary or not row.get("complete",false) or not row.get("exterior_lights") is Array or not row.get("actor_bounds") is Array:return {}
	var lights:Array[DirectionalLight3D]=[]
	var bounds:Array[AABB]=[]
	for light in row.exterior_lights:
		if not is_instance_valid(light) or not light is DirectionalLight3D:return {}
		lights.append(light)
	for box in row.actor_bounds:
		if not box is AABB or not box.is_finite():return {}
		bounds.append(box)
	if int(row.get("world_layer",0))>=int(row.get("hud_layer",0)) or int(row.get("interior_mask",0))<=0:return {}
	return {"interior_mask":int(row.interior_mask),"world_layer":int(row.world_layer),"hud_layer":int(row.hud_layer),"exterior_lights":lights,"actor_bounds":bounds}
func _view_contract(slot:int,site:Dictionary)->bool:
	var pl=main.player(slot)
	if pl==null:return false
	if pl.remote:return network_ready()
	var row:=_view_data(slot,site)
	return not row.is_empty() and session._view_isolation_valid(site.room,pl.cam.cam,int(row.interior_mask),row.exterior_lights)

func _release_visual_layers(slot:int)->void:
	var old:Dictionary=_camera_masks.get(slot,{})
	_camera_masks.erase(slot)
	if is_instance_valid(old.get("cam")) and old.cam.cull_mask!=int(old.mask):old.cam.cull_mask=int(old.mask)
	var lease:Dictionary=_actor_masks.get(slot,{})
	_actor_masks.erase(slot)
	var actor=lease.get("actor")
	if is_instance_valid(actor):actor.remove_meta("dungeon_visual_lease")
	# A real long-lived actor can spawn and free many temporary mesh
	# children during dungeon combat. Do not use freed Object values as
	# Dictionary keys during camera restoration. Stable native instance
	# IDs retain exact original masks, with no stale strong Object key.
	var record:Dictionary=lease.get("geometry",{})
	for id:int in record:
		if not is_instance_id_valid(id):continue
		var geo=instance_from_id(id)
		if is_instance_valid(geo) and geo is GeometryInstance3D and geo.layers!=int(record[id]):geo.layers=int(record[id])

func _apply_visual_layers(slot:int,pl,mask:int,actor_only:bool=false)->void:
	var camera:Camera3D=pl.cam.cam
	var existing:Dictionary=_actor_masks.get(slot,{})
	if not existing.is_empty() and existing.actor!=pl.pet:_release_visual_layers(slot)
	if not actor_only:
		if not _camera_masks.has(slot):_camera_masks[slot]={"cam":camera,"mask":camera.cull_mask}
		if camera.cull_mask!=mask:camera.cull_mask=mask
	if not _actor_masks.has(slot):_actor_masks[slot]={"actor":pl.pet,"geometry":{}}
	if not pl.pet.has_meta("dungeon_visual_lease"):pl.pet.set_meta("dungeon_visual_lease",true)
	var record:Dictionary=_actor_masks[slot].geometry
	# Preserve actual live geometry (including reparented live geometry
	# from the original lease), but discard deleted native objects.
	# This bounds the record over long battles and prevents stale keys.
	for id:int in record.keys():
		if not is_instance_id_valid(id):record.erase(id)
	for geo:GeometryInstance3D in pl.pet.find_children("*","GeometryInstance3D",true,false):
		var id:int=geo.get_instance_id()
		if not record.has(id):record[id]=geo.layers
		if geo.layers!=mask:geo.layers=mask

func _refresh_view(slot:int)->void:
	var pl=main.player(slot)
	var visit:Dictionary=session.controller.visits.active_visit(slot)
	if pl==null or visit.is_empty() or not sites.has(str(visit.dungeon)):
		session.release_view(slot);_release_visual_layers(slot);return
	if session._needs_recovery.has(slot):
		session.release_view(slot);_release_visual_layers(slot);return
	var site:Dictionary=sites[str(visit.dungeon)]
	if pl.remote:
		# A host player's own camera must see actual LAN companions in the
		# same private room, even though the remote seat has no local viewport.
		session.release_view(slot)
		var mask:int=int(preload("res://scripts/dungeons/dungeon_surface_owner.gd").ROOM_MASKS.get(str(visit.dungeon),0))
		if mask>0:_apply_visual_layers(slot,pl,mask,true)
		return
	if not _view_contract(slot,site):
		session.release_view(slot);_release_visual_layers(slot);session._recover(slot,pl.pet);return
	var row:=_view_data(slot,site)
	if row.is_empty():_release_visual_layers(slot);session._recover(slot,pl.pet);return
	_apply_visual_layers(slot,pl,int(row.interior_mask))
	if not session._views.has(slot):
		if not session.attach_view(slot,pl.cam.cam,pl.vp,int(row.interior_mask),row.exterior_lights,int(row.world_layer),int(row.hud_layer)):
			_release_visual_layers(slot);session._recover(slot,pl.pet);return
	session.update_view(slot,row.actor_bounds,true)

func finish_retired(slot:int)->void:
	var old:Variant=retired_bodies.get(slot)
	retired_bodies.erase(slot)
	if not is_instance_valid(old):return
	if old!=main.stiffles and old!=main.larry and not main._owned(old):
		main._release_npc_name(old.char_name)
		old.queue_free()

## Native canonical roster is selected by Main, then reserved by exact
## object. No guest actor ID, wildcard authorization or unowned impostor.
func authorize_candidate(slot:int,old:CharacterBody3D,next:CharacterBody3D)->bool:
	var row:Dictionary=roster_reservations.get(slot,{})
	return not row.is_empty() and main.player(slot)!=null and main.player(slot).pet==old and row.old==old and row.next==next and next.get_parent()==main and game.wallet_owner(next)==0

func queue_pick(slot:int,name_:String,sender:int=0)->bool:
	if not has_visit(slot) or picks.has(slot):return false
	var pl=main.player(slot)
	if pl==null or pl.leaving or bool(pl.remote)!=(sender>1):return false
	# A real menu can be paused/blocked during selection: retain only host
	# request and exact previous canonical actor, then execute after release.
	if sender>1 and (not is_instance_valid(main.net) or not main.net.guests.has(sender) or int(main.net.guests[sender].slot)!=slot):return false
	picks[slot]={"name":name_,"old":pl.pet.get_instance_id(),"sender":sender,"deadline":Time.get_ticks_msec()+MAX_PICK_AGE_MS}
	return true

func request_departure(slot:int,local_leave:bool=false)->bool:
	if not has_visit(slot):return true
	departures[slot]=local_leave
	session.before_seat_detach(slot)
	# A synchronous actual respawn signal may have confirmed already.
	if not has_visit(slot):
		departures.erase(slot);return true
	return false

func request_all_returns()->void:
	for slot in range(1,6):
		if has_visit(slot):request_departure(slot)

func _physics_process(_dt:float)->void:
	if not POLICY.live_host(main):return
	session.tick_environment(_dt)
	for slot:int in picks.keys():
		var p:Dictionary=picks[slot];var pl=main.player(slot)
		if pl==null or pl.pet.get_instance_id()!=int(p.old) or not has_visit(slot) or Time.get_ticks_msec()>int(p.deadline):
			picks.erase(slot);continue
		if main.menu_for(slot)!=null or pl.pet.menu_input_blocked:continue
		if p.sender>1 and POLICY.actor_for_admitted_remote(main,int(p.sender))!=pl.pet:continue
		if not pl.pet.is_on_floor():continue
		picks.erase(slot)
		main._dungeon_apply_queued_pick(pl,str(p.name),int(p.sender))
	for slot:int in departures.keys():
		if has_visit(slot):
			var pl=main.player(slot)
			if pl!=null and not pl.pet.death_active and not session._needs_recovery.has(slot):session.before_seat_detach(slot)
			continue
		var local:bool=departures[slot]
		departures.erase(slot)
		if local and main.player(slot)!=null:main.leave(main.player(slot))
	for slot in range(1,6):
		if has_visit(slot) or session._views.has(slot) or _actor_masks.has(slot):_refresh_view(slot)

func _exit_tree()->void:
	for slot:int in _actor_masks.keys():_release_visual_layers(slot)
