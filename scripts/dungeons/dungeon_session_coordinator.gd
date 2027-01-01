extends Node
## Host-only coordinator for approved DungeonCatalog entries.
## Empty canonical catalog stays inert. No public RPC, arbitrary client pose,
## direct award, saved checkpoint write, or speculative scene placement.
const PULL:=preload("res://scripts/dungeons/portal_pull.gd")
const PORTAL_AUDIO:=preload("res://scripts/ambient/portal_soundscape.gd")
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const CONTROLLER:=preload("res://scripts/dungeons/dungeon_portal_controller.gd")
const LIGHTING:=preload("res://scripts/dungeons/dungeon_camera_lighting.gd")
const BREATH:=preload("res://scripts/dungeons/dungeon_world_breath.gd")
const VIEW_INDEX:=preload("res://scripts/dungeons/dungeon_view_registry.gd")
var view_index=VIEW_INDEX.new()
var controller=CONTROLLER.new()
var lighting=LIGHTING.new()
var _main:Node
var _game:Node
var _transport:Callable
var _combat_factory:Callable
var _native_checkpoint:Callable
var _review:bool=false
var _mounted:Dictionary={}
var _mounting:Dictionary={}
var _owners:Dictionary={}
var _actors:Dictionary={}
var _seen_actor:Dictionary={}
var _encounters:Dictionary={}
var _views:Dictionary={}
var _room_phase:Dictionary={}
var _needs_recovery:Dictionary={}
var _pending_handoff:Dictionary={}
var _shared_rooms:Dictionary={}
var _hazard_frames:Dictionary={} # transient host observation; never a checkpoint or RPC

## Main supplies vetted native movement and recovery hooks. Review path
## cannot grant a Game wallet tool: its receipt comes only from the actual
## authored Hall signal. Production requires the incoming encounter factory.
func configure(main_:Node,game_:Node,transport:Callable,checkpoint_recovery:Callable,combat_factory:Callable=Callable(),review_only:bool=false)->bool:
	if is_instance_valid(_main) or not is_instance_valid(main_) or not is_instance_valid(game_) or not transport.is_valid() or not checkpoint_recovery.is_valid():return false
	if main_.get_node_or_null("/root/Game")!=game_:return false
	if not review_only and not combat_factory.is_valid():return false
	if not view_index.begin(main_.get_tree()):return false
	_main=main_;_game=game_;_transport=transport;_native_checkpoint=checkpoint_recovery;_combat_factory=combat_factory;_review=review_only
	return true

func _host()->bool:return is_instance_valid(_main) and is_instance_valid(_game) and POLICY.live_host(_main) and _main.get_node_or_null("/root/Game")==_game

## Only the catalog's exact approved interior transform is used. The
## surface root has already been truly authored and mounted by Main's
## physical world owner. No fallback guessed placement. In review only
## the isolated fixture catalog supplies its known test transform.
func mount_from_catalog(dungeon:String,surface:Node3D,parent:Node3D,frame_builder:Callable)->bool:
	if not frame_builder.is_valid() or not _host() or _mounting.has(dungeon) or _mounted.has(dungeon) or not CATALOG.scene_ready(dungeon):return false
	var site:=CATALOG.approved_site(dungeon)
	if not is_instance_valid(surface) or not surface.is_inside_tree() or not _main.is_ancestor_of(surface) or not is_instance_valid(parent) or not parent.is_inside_tree() or (parent!=_main and not _main.is_ancestor_of(parent)):return false
	if not site.get("interior_world_transform") is Transform3D or not site.get("surface_world_transform") is Transform3D:return false
	if not surface.global_transform.is_equal_approx(site.surface_world_transform):return false
	var world_pose:Transform3D=site.interior_world_transform
	if not world_pose.is_finite() or absf(world_pose.basis.determinant()-1.)>.01:return false
	var scene:=load(str(site.interior_scene)) as PackedScene
	if scene==null:return false
	var room:=scene.instantiate() as Node3D
	if room==null:return false
	# Transform before add_child. AnimatableBody startup sync otherwise
	# caches the wrong world transform and leaves physical colliders behind.
	room.transform=parent.global_transform.affine_inverse()*world_pose
	_mounting[dungeon]=true
	parent.add_child(room)
	if not bool(frame_builder.call(room)):
		_mounting.erase(dungeon);room.queue_free();return false
	await get_tree().physics_frame
	await get_tree().physics_frame
	_mounting.erase(dungeon)
	if not _host() or not is_instance_valid(room) or not room.global_transform.is_equal_approx(world_pose) or not adopt_reviewed_mount(dungeon,surface,room):
		if is_instance_valid(room):room.queue_free()
		return false
	_mounted[dungeon].owned_room=true
	return true

## General vetted authored mount entry. Campaign callers must match
## exact catalog world transforms; review fixture may adopt an already
## constructed room with the exact native controller site contract.
func adopt_reviewed_mount(dungeon:String,surface:Node3D,room:Node3D)->bool:
	if not _host() or _mounted.has(dungeon) or not CATALOG.scene_ready(dungeon):return false
	var site:=CATALOG.approved_site(dungeon)
	if _review and not bool(site.get("review_only",false)):return false
	if not _review:
		if not site.get("surface_world_transform") is Transform3D or not site.get("interior_world_transform") is Transform3D:return false
		if not surface.global_transform.is_equal_approx(site.surface_world_transform) or not room.global_transform.is_equal_approx(site.interior_world_transform):return false
	if not room.has_method("begin") or not room.has_method("end") or not room.has_method("interact"):return false
	if not _review and (not room.has_method("require_campaign_combat") or not room.has_method("bind_dungeon_encounter") or not room.has_method("combat_reward_ready")):return false
	if not controller.mount_approved(_main,dungeon,surface,room):return false
	var gate:=surface.get_node_or_null(NodePath(str(site.surface_gate_path))) as Node3D
	var exit:=room.get_node_or_null(NodePath(str(site.interior_exit_path))) as Node3D
	var entry:=room.get_node_or_null(NodePath(str(site.interior_entry_path))) as Node3D
	if gate==null or exit==null or entry==null:
		controller.unmount_if_clear(dungeon);return false
	_mounted[dungeon]={"surface":surface,"room":room,"gate":gate,"exit":exit,"entry":entry,"opening":site.get("aperture",Vector2(2.4,3.2)),"owned_room":false}
	_room_phase[dungeon]=0.
	if not _review:
		var aperture:Vector2=_mounted[dungeon].opening
		var offset:=Vector3.UP*(aperture.y*.5+.10)
		PORTAL_AUDIO.track(_main,gate,offset,true,_audible_portal.bind(dungeon,false))
		PORTAL_AUDIO.track(_main,exit,offset,false,_audible_portal.bind(dungeon,true))
	return true

## The same authoritative seat eligibility and occupied-room membership
## govern the portal field, without requesting/consuming a native input edge.
func _audible_portal(slot:int,actor:Node3D,dungeon:String,inside:bool)->bool:
	if _review or not _host() or not _mounted.has(dungeon) or POLICY.local_actor(_main,slot)!=actor:return false
	var runtime:=get_parent()
	if not is_instance_valid(runtime) or not runtime.has_method("network_ready") or not runtime.network_ready() or not runtime.sites.has(dungeon):return false
	var row:Dictionary=controller.visits.active_visit(slot)
	if not controller.visits.pending_visit(slot).is_empty():return false
	if inside:return not row.is_empty() and str(row.dungeon)==dungeon
	if not row.is_empty():return false
	if _shared(dungeon):return controller.shared_admission_allowed(dungeon,slot,actor as CharacterBody3D)
	return not _owners.has(dungeon) or int(_owners[dungeon])==slot

## Explicit vetted shared-room opt-in only after real native mount. Existing
## one-seat behavior remains default for all other rooms.
func enable_shared_hall()->bool:return enable_shared_room("hall_of_mirrors")

func enable_shared_room(dungeon:String)->bool:
	if not _host() or _review or _shared_rooms.has(dungeon) or not _mounted.has(dungeon):return false
	if not controller.enable_shared_room(_main,dungeon):return false
	_shared_rooms[dungeon]=true
	return true

func _shared(dungeon:String)->bool:return _shared_rooms.has(dungeon) and controller.is_shared_mode(dungeon)

func room_for(dungeon:String)->Node3D:
	return _mounted.get(dungeon,{}).get("room") as Node3D

## Called only from the host Pet input dispatcher after _read_input,
## before Powers.steer publishes last_interact_t to old NPC/quest systems.
## Actor and seat are checked against local registry or authenticated
## NetCoop admission. Impersonated slots/packet positions are never read.
# Read-only hint uses the same mounted gate aperture and local entitlement
# as the actual B dispatcher. No probing physical landing transitions.
func publish_portal_hint(actor:CharacterBody3D,slot:int)->void:
	if _review or not _host() or POLICY.local_actor(_main,slot)!=actor:return
	if _needs_recovery.has(slot) or _pending_handoff.has(slot) or not controller.visits.pending_visit(slot).is_empty():return
	var visit:Dictionary=controller.visits.active_visit(slot)
	if not visit.is_empty():
		var id:=str(visit.dungeon)
		if not _mounted.has(id) or _actors.get(slot,0)!=actor.get_instance_id() or (not _shared(id) and _owners.get(id,0)!=slot) or (_shared(id) and controller.shared_group_key_for(slot,actor).is_empty()):return
		var row:Dictionary=_mounted[id]
		if not _audible_portal(slot,actor,id,true):return
		if POLICY.in_front(row.exit,actor,row.opening):
			preload("res://scripts/ui/context_interaction_offers.gd").publish(actor,row.exit,"Leave dungeon","interact",3.)
		elif row.room.has_method("publish_interaction_hint"):
			row.room.publish_interaction_hint(slot,actor)
		return
	var target:Node3D=null
	for id:String in _mounted:
		var row:Dictionary=_mounted[id]
		if not POLICY.in_front(row.gate,actor,row.opening):continue
		if target!=null:return # ambiguous portal, as in route_press
		if not _audible_portal(slot,actor,id,false):return
		target=row.gate
	if target!=null:preload("res://scripts/ui/context_interaction_offers.gd").publish(actor,target,"Enter dungeon","interact",3.)

func route_press(actor:CharacterBody3D,inp:Dictionary)->Dictionary:
	var result:Dictionary={"consumed":false,"transitioned":false,"reply":""}
	if not bool(inp.get("interact",false)) or not _host() or not is_instance_valid(actor) or not _game.has_method("wallet_owner"):return result
	var slot:int=_game.wallet_owner(actor)
	if slot<1 or slot>5:return result
	var pl=_main.player(slot)
	if pl==null or pl.pet!=actor:return result
	var sender:=0
	if pl.remote:
		if not is_instance_valid(_main.net):return result
		for id:Variant in _main.net.guests:
			if POLICY.authenticated_remote_slot(_main,int(id))==slot and POLICY.actor_for_admitted_remote(_main,int(id))==actor:
				if sender!=0:return result # ambiguous transport ownership
				sender=int(id)
		if sender==0:return result
	elif POLICY.local_actor(_main,slot)!=actor:
		return result
	var visit:Dictionary=controller.visits.active_visit(slot)
	var pending:Dictionary=controller.visits.pending_visit(slot)
	var target:String=""
	if not pending.is_empty() or _needs_recovery.has(slot) or _pending_handoff.has(slot):return _consume(actor,inp,result,"Recovering at your last kettle")
	if not visit.is_empty():
		target=str(visit.dungeon)
		if not _mounted.has(target) or (not _shared(target) and _owners.get(target,0)!=slot) or (_shared(target) and controller.shared_group_key_for(slot,actor).is_empty()) or _actors.get(slot,0)!=actor.get_instance_id():
			return _consume(actor,inp,result,"Dungeon seat unavailable")
	else:
		for id:String in _mounted:
			var row:Dictionary=_mounted[id]
			if POLICY.in_front(row.gate,actor,row.opening):
				if target!="":return _consume(actor,inp,result,"Portal alignment unavailable")
				target=id
		if target=="":return result # untouched: legacy NPC/shop/quest routes
	# All B presses while inside are exclusive, and entering a real front
	# portal is exclusive even if the room is occupied or entry denied.
	if not _shared(target) and _owners.has(target) and int(_owners[target])!=slot:
		return _consume(actor,inp,result,"Chamber occupied; wait for the other adventurer")
	var row:Dictionary=_mounted[target]
	if visit.is_empty() and sender>0 and _main.net.has_method("dungeon_entry_peer_ready") and not _main.net.dungeon_entry_peer_ready(slot,target):
		return _consume(actor,inp,result,"Dungeon preparing; try the portal again")
	if visit.is_empty() and _shared(target) and not controller.shared_admission_allowed(target,slot,actor):
		return _consume(actor,inp,result,"That seat belonged to a different adventurer in this room")
	if _seen_actor.get(slot,0)!=actor.get_instance_id():
		controller._seed_edge(slot,actor);_seen_actor[slot]=actor.get_instance_id()
	var edge_time:float=float(actor.power_t)
	# Temporarily expose this native edge only to the dungeon controller.
	# Do not keep the public recent timestamp after a handled dungeon edge.
	if not is_finite(edge_time):return _consume(actor,inp,result,"Invalid interaction")
	actor.last_interact_t=edge_time
	var tx:Dictionary=controller.prepare_remote(_main,_game,target,sender) if sender>0 else controller.prepare_local(_main,_game,target,slot)
	if tx.is_empty() and not _review and not visit.is_empty() and POLICY.in_front(row.exit,actor,row.opening):
		# The exact deliberate exit edge was spent checking the physical
		# pads. Never run an interior puzzle B or strand the visitor.
		var seen:Dictionary=controller._seen_interaction.get(slot,{})
		if int(seen.get("actor_id",0))==actor.get_instance_id() and float(seen.get("time",-1.))==edge_time and _game.checkpoint_for(slot).is_equal_approx(visit.surface_checkpoint):
			_recover(slot,actor);result.transitioned=true
			return _consume(actor,inp,result,"Return obstructed; recovering at last kettle")
	if not tx.is_empty():
		var entering:=str(tx.direction)=="enter"
		if entering:
			if not _actual_body_fits(actor,tx.return_pad.floor):
				controller.visits.cancel_pending(slot,int(tx.token))
				return _consume(actor,inp,result,"Return landing obstructed")
			if not _shared(target) and not row.room.begin(slot):
				controller.visits.cancel_pending(slot,int(tx.token))
				return _consume(actor,inp,result,"Room currently occupied")
			if not _owners.has(target):_owners[target]=slot
			_actors[slot]=actor.get_instance_id()
			if not _review and not _shared(target):row.room.require_campaign_combat(_key(tx))
		var from:=actor.global_position
		if not _actual_body_fits(actor,tx.target.floor):
			controller.visits.cancel_pending(slot,int(tx.token))
			if entering:_release_visit(target,slot)
			elif not _review:
				_recover(slot,actor);result.transitioned=true
				return _consume(actor,inp,result,"Return obstructed; recovering at last kettle")
			return _consume(actor,inp,result,"It seems our hero is too large")
		# Host's real transport receives only prepared immutable ledger row;
		# it performs residency/collision checks and native actor relocation.
		var moved:bool=bool(_transport.call(actor,tx.duplicate(true)))
		if moved and controller.confirm_native_arrival(_main,_game,slot,int(tx.token)):
			if entering:
				if not _review and not _begin_combat(target,slot,actor):
					_recover(slot,actor)
					result.transitioned=true
					return _consume(actor,inp,result,"Dungeon encounter unavailable")
			else:_release_visit(target,slot)
			if not _review:
				PORTAL_AUDIO.crossing(_main,actor)
				for place:Vector3 in [from,actor.global_position]:PULL.surge_at(_main.get_tree(),place)
			result.transitioned=true
			return _consume(actor,inp,result,"Entered "+CATALOG.display_name_for(target) if entering else "Returned to the exact surface pad")
		if actor.global_position.distance_to(from)<.05 and _game.checkpoint_for(slot).is_equal_approx(tx.surface_checkpoint):
			controller.visits.cancel_pending(slot,int(tx.token))
			if entering:_release_visit(target,slot)
			elif not _review:
				_recover(slot,actor);result.transitioned=true
		else:
			# Partial movement/failed confirm must never cancel occupancy
			# blindly or turn interior coordinates into a saved checkpoint.
			_recover(slot,actor);result.transitioned=true
		return _consume(actor,inp,result,"Portal travel blocked")
	if not visit.is_empty():
		# Entrance and exit prepare checked first. No extra action on this B.
		var answer:String=""
		if _review:
			# The standalone fixture's actual native scene signal is a
			# preview receipt only; never call Game wallet here.
			answer=str(row.room.interact(slot,actor))
		else:
			answer=controller.interact_remote(_main,_game,sender) if sender>0 else controller.interact_local(_main,_game,slot)
		return _consume(actor,inp,result,answer)
	return _consume(actor,inp,result,"Portal entry blocked")

## Actual body collider clearance beyond the shared conservative entry
## envelope. Never shrink the hero to fit: a large selected roster actor
## receives a neutral hint and can return with another compatible body.
func _actual_body_fits(actor:CharacterBody3D,floor_:Vector3,extra_exclude:Array[RID]=[],candidate_disabled_shape:bool=false)->bool:
	if not floor_.is_finite() or not is_instance_valid(actor):return false
	var found:=false
	var space:=actor.get_world_3d().direct_space_state
	for node in actor.get_children():
		if not node is CollisionShape3D or (node.disabled and not candidate_disabled_shape) or node.shape==null:continue
		found=true
		var qp:=PhysicsShapeQueryParameters3D.new()
		qp.shape=node.shape;qp.collision_mask=POLICY.BODY_MASK
		var excluded:Array[RID]=[actor.get_rid()]
		excluded.append_array(extra_exclude);qp.exclude=excluded
		qp.transform=node.global_transform
		qp.transform.origin+=floor_+Vector3.UP*.065-actor.global_position
		if not space.intersect_shape(qp,1).is_empty():return false
	return found

func _consume(actor:CharacterBody3D,inp:Dictionary,result:Dictionary,reply:String)->Dictionary:
	result.consumed=true;result.reply=reply;inp.interact=false
	# Suppress other legacy consumer's same physics edge and recent-B age.
	# Dungeon controller already holds monotonic last_seen private stamp.
	actor.last_interact_t=float(actor.power_t)-10.0
	for key:String in ["action","action_held","signature","jui"]:inp[key]=false
	if result.transitioned:
		# Main/Pet caller must return this physics frame on transition.
		# No movement, jump, attack, swap or alternate dispatch after relocate.
		for k:String in ["jump","action","action_held","signature","sprint","hold","jui"]:inp[k]=false
		inp.move=Vector3.ZERO
	return result

static func _key(row:Dictionary)->String:
	# Prepared row has the same host entry token that becomes visit_token
	# at commit; the exact shared controller now owns the canonical format.
	var identity:Dictionary=row.duplicate(true)
	if not identity.has("visit_token"):identity["visit_token"]=int(identity.get("token",0))
	return CONTROLLER.combat_visit_key(identity)

func _begin_combat(dungeon:String,slot:int,actor:CharacterBody3D)->bool:
	var row:Dictionary=_mounted[dungeon]
	var visit:Dictionary=controller.visits.active_visit(slot)
	if int(visit.get("visit_token",0))<=0 or not _combat_factory.is_valid():return false
	var key:=controller.shared_group_key_for(slot,actor) if _shared(dungeon) else _key(visit)
	if key.is_empty():return false
	var existing=_encounters.get(dungeon)
	if _shared(dungeon) and is_instance_valid(existing):
		# Hall's actual group admission added this seat to existing encounter.
		return existing.active and existing.visit_key==key and existing.seats.get(slot)==actor
	var encounter:Node=_combat_factory.call() as Node
	if not is_instance_valid(encounter) or not encounter.has_method("begin_visit"):return false
	row.room.add_child(encounter)
	_encounters[dungeon]=encounter
	# Real room-local reviewed arenas, actual admitted owner and visibility
	# delegates come from host only. Other seats stay out of this chamber.
	var bodies:Dictionary={slot:actor}
	var ok:=bool(encounter.begin_visit(key,dungeon,true,row.room,bodies,encounter.reviewed_arenas(dungeon),Callable(self,"_combat_seat_ready"),Callable(self,"_combat_actor_seen")))
	if not ok or not bool(row.room.bind_dungeon_encounter(encounter,true)):
		if encounter.has_method("end_visit"):encounter.end_visit()
		_encounters.erase(dungeon);encounter.queue_free();return false
	_encounters[dungeon]=encounter
	return true

func _combat_seat_ready(slot:int,actor:CharacterBody3D)->bool:
	if not _host() or not is_instance_valid(actor):return false
	var seat=_main.player(slot)
	var visit:Dictionary=controller.visits.active_visit(slot)
	var prep:Dictionary=_pending_handoff.get(slot,{})
	if bool(prep.get("grouped",false)) and Engine.get_physics_frames()-int(prep.frame)<=3:return false
	if seat!=null and seat.remote and is_instance_valid(_main.net) and _main.net.has_method("dungeon_combat_peer_ready") and not _main.net.dungeon_combat_peer_ready(slot,actor):return false
	return seat!=null and seat.pet==actor and not seat.leaving and not visit.is_empty() and _actors.get(slot,0)==actor.get_instance_id() and _game.wallet_owner(actor)==slot

## Conservative default visibility: host admitted actor in active native
## chamber. Real campaign can add explicit visibility/frustum tests in
## the encounter adapter; no client claim grants damage or completion.
func _combat_actor_seen(slot:int,enemy:Node3D)->bool:
	# Encounter's source callback supplies the ENEMY, not target actor.
	# Match authenticated seat member and actual registered enemy in its
	# current mounted encounter. Native strike LOS/support follow separately.
	if not is_instance_valid(enemy) or not enemy.is_inside_tree() or not enemy.visible:return false
	var pl=_main.player(slot)
	if pl==null or not is_instance_valid(pl.pet) or not _combat_seat_ready(slot,pl.pet):return false
	var visit:Dictionary=controller.visits.active_visit(slot)
	var encounter=_encounters.get(str(visit.get("dungeon","")))
	return is_instance_valid(encounter) and encounter.active and encounter.actors.values().has(enemy) and encounter.seats.get(slot)==pl.pet and enemy.get_world_3d()==pl.pet.get_world_3d()

func _release_visit(dungeon:String,slot:int)->void:
	_hazard_frames.erase(slot)
	if _shared(dungeon):
		_actors.erase(slot);_needs_recovery.erase(slot);_pending_handoff.erase(slot)
		release_view(slot)
		var remaining:Dictionary=controller.shared_group_snapshot(dungeon)
		if not remaining.is_empty() and not remaining.members.is_empty():
			_owners[dungeon]=int(remaining.members.keys()[0])
			return # other member keeps same room, encounter, group key.
		var finished_encounter=_encounters.get(dungeon)
		if is_instance_valid(finished_encounter):
			if finished_encounter.active:finished_encounter.end_visit()
			finished_encounter.queue_free()
		_encounters.erase(dungeon);_owners.erase(dungeon)
		return
	var encounter=_encounters.get(dungeon)
	if is_instance_valid(encounter):
		encounter.end_visit();encounter.queue_free()
	_encounters.erase(dungeon)
	var room:=room_for(dungeon)
	if is_instance_valid(room):room.end(slot)
	_owners.erase(dungeon);_actors.erase(slot);_needs_recovery.erase(slot);_pending_handoff.erase(slot)
	release_view(slot)

func _recover(slot:int,actor:CharacterBody3D)->void:
	_needs_recovery[slot]=true
	_native_checkpoint.call(actor,slot) # actual ordinary-kettle path only

## Call from actual Pet.respawned, after ordinary streamed checkpoint
## transport completes. Never clear merely because die() was requested.
func confirm_kettle_recovery(slot:int)->bool:
	if not _host():return false
	var active:Dictionary=controller.visits.active_visit(slot)
	var pending:Dictionary=controller.visits.pending_visit(slot)
	var row:Dictionary=active if not active.is_empty() else pending
	if row.is_empty() or not controller.confirm_native_checkpoint_recovery(_main,_game,slot):return false
	_release_visit(str(row.dungeon),slot)
	return true

## The real Pet must add this native bounded side velocity to its desired
## horizontal movement once, after normal movement forces, never accumulate
## it over frames. The source is the host's last physical hazard observation,
## tied to the exact admitted actor and at most one physics frame old.
func hazard_velocity(actor:CharacterBody3D)->Vector3:
	if not _host() or not is_instance_valid(actor) or actor.death_active:return Vector3.ZERO
	var slot:int=_game.wallet_owner(actor)
	var row:Dictionary=_hazard_frames.get(slot,{})
	if row.is_empty() or int(row.actor)!=actor.get_instance_id() or _actors.get(slot,0)!=actor.get_instance_id() or controller.visits.active_visit(slot).is_empty() or _needs_recovery.has(slot):return Vector3.ZERO
	var age:int=Engine.get_physics_frames()-int(row.frame)
	return row.push if age>=0 and age<=1 else Vector3.ZERO

## Only authored descendants of the actual mounted room can represent
## temporary recovery landings. No client point or new saved checkpoint.
func _hazard_marker(dungeon:String,room:Node3D,seat:int,actor:CharacterBody3D,at:Vector3)->Node3D:
	var marker:Node3D=_mounted[dungeon].entry
	if dungeon=="mountain_of_knives":
		var refuge:=room.get_node_or_null(NodePath("FirstRefuge")) as Marker3D
		if is_instance_valid(refuge) and at.distance_to(refuge.global_position)<.15:marker=refuge
	elif room.has_method("hazard_recovery_marker"):
		var authored:Variant=room.hazard_recovery_marker(seat,actor,at)
		if not authored is Marker3D:return null
		marker=authored
	if not is_instance_valid(marker) or not room.is_ancestor_of(marker) or marker.get_world_3d()!=actor.get_world_3d() or marker.global_position.distance_to(at)>.15:return null
	return marker

## Called once per physical Pet frame before generic Valley/pit fall logic.
## The host alone observes Mountain's actual grounded traversal, blade
## contact and wind overlap. Other rooms retain their existing fall API.
## Combat-tagged falls still invoke native Pet.die then ordinary kettle.
func owns_fall_check(actor:CharacterBody3D)->bool:
	if not _host() or not is_instance_valid(actor):return false
	var slot:int=_game.wallet_owner(actor)
	var row:Dictionary=controller.visits.active_visit(slot)
	if row.is_empty() or _actors.get(slot,0)!=actor.get_instance_id():return false
	if _needs_recovery.has(slot) or actor.death_active:
		_hazard_frames.erase(slot);return true
	var dungeon:=str(row.dungeon)
	var room:=room_for(dungeon)
	if not is_instance_valid(room):
		_hazard_frames.erase(slot);_recover(slot,actor);return true
	var at:Variant=null
	if dungeon=="weaver_maidens_loom" and room.has_method("update_safe_position") and actor.is_on_floor():room.update_safe_position(slot,actor)
	var frame:int=Engine.get_physics_frames()
	var last:Dictionary=_hazard_frames.get(slot,{})
	if dungeon=="mountain_of_knives" and room.has_method("observe_actor") and room.has_method("hazard_recovery_position") and (last.is_empty() or int(last.frame)!=frame):
		var observation:Dictionary=room.observe_actor(slot,actor)
		var push:Variant=observation.get("push_velocity",Vector3.ZERO)
		var bounded:Vector3=push.slide(Vector3.UP).limit_length(4.2) if push is Vector3 and push.is_finite() else Vector3.ZERO
		_hazard_frames[slot]={"actor":actor.get_instance_id(),"frame":frame,"push":bounded}
		at=room.hazard_recovery_position(slot,actor)
	if not at is Vector3 and room.has_method("fall_recovery_position"):at=room.fall_recovery_position(slot,actor)
	if actor.death_active:
		_hazard_frames.erase(slot);return true # encounter handled lethal tagged fall
	if at is Vector3 and at.is_finite():
		_hazard_frames.erase(slot)
		var marker:=_hazard_marker(dungeon,room,slot,actor,at)
		var landing:=POLICY.inspect_landing(marker,[actor.get_rid()])
		if landing.is_empty() or at.distance_to(landing.floor)>.50 or not _actual_body_fits(actor,landing.floor):
			_recover(slot,actor);return true
		var tx:Dictionary={"direction":"hazard_recover","dungeon":row.dungeon,"site":row.site,"actor_id":actor.get_instance_id(),"surface_checkpoint":row.surface_checkpoint,"target":{"floor":landing.floor,"yaw":landing.yaw}}
		if not bool(_transport.call(actor,tx)) or actor.global_position.distance_to(landing.floor)>.75:_recover(slot,actor)
	return true

## Save path consults the explicit pre-visit ordinary kettle. Never serialize
## travel/interior world coordinates as a native overworld checkpoint.
func saved_surface_checkpoint(slot:int)->Vector3:
	var saved:Vector3=controller.visits.surface_checkpoint(slot)
	return saved if saved.is_finite() else _game.checkpoint_for(slot)

## Check native support under the actual replacement body's collision
## footprint, not just its centre. Scope known supported Pet primitive
## shapes (box, capsule, cylinder or sphere); unknown shape fail closed.
func _handoff_support(actor:CharacterBody3D,floor_:Vector3,old:CharacterBody3D)->bool:
	var space:=actor.get_world_3d().direct_space_state
	var excludes:Array[RID]=[actor.get_rid()]
	if is_instance_valid(old):excludes.append(old.get_rid())
	var found:=false
	for col in actor.get_children():
		if not col is CollisionShape3D or col.shape==null:continue
		var half:=Vector2.ZERO
		if col.shape is BoxShape3D:half=Vector2(col.shape.size.x,col.shape.size.z)*.5
		elif col.shape is CapsuleShape3D or col.shape is SphereShape3D or col.shape is CylinderShape3D:half=Vector2.ONE*col.shape.radius
		else:return false
		found=true
		var center:Vector3=floor_+(col.global_position-actor.global_position).slide(Vector3.UP)
		for sample:Vector2 in POLICY.LANDING_SAMPLES:
			var off:Vector3=(col.global_basis.x*sample.x*half.x+col.global_basis.z*sample.y*half.y).slide(Vector3.UP)*.85
			var at:Vector3=center+off
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.70,at-Vector3.UP*.65,POLICY.FLOOR_MASK,excludes))
			if hit.is_empty() or hit.normal.y<POLICY.MIN_NORMAL_Y or absf(hit.position.y-floor_.y)>POLICY.MAX_FLOOR_STEP:return false
	return found

## Same-seat roster switch handshake. Main must choose an actual canonical
## unowned native body before mutation; grouped mode requires its explicit
## host roster authorization callback and explicit room handoff methods.
## Never create a new visit, reward, health, checkpoint or network authority.
func prepare_actor_handoff(slot:int,old:CharacterBody3D,next:CharacterBody3D)->bool:
	if not _host() or _pending_handoff.has(slot) or _needs_recovery.has(slot) or not is_instance_valid(old) or not is_instance_valid(next):return false
	var visit:Dictionary=controller.visits.active_visit(slot)
	var dungeon:=str(visit.get("dungeon",""))
	var grouped:=_shared(dungeon)
	if grouped and dungeon not in CONTROLLER.SHARED_ROOM_ALLOWLIST:return false
	var seat=_main.player(slot)
	if visit.is_empty() or seat==null or seat.pet!=old or _actors.get(slot,0)!=old.get_instance_id() or not old.is_on_floor() or old.death_active:return false
	if not next.is_inside_tree() or next==old or next.controlled or next.puppet or next.death_active or old.get_world_3d()!=next.get_world_3d():return false
	for i:int in range(1,6):
		var other=_main.player(i)
		if other!=null and other.pet==next:return false
	var ray:=PhysicsRayQueryParameters3D.create(old.global_position+Vector3.UP*.28,old.global_position-Vector3.UP*.48,POLICY.FLOOR_MASK,[old.get_rid(),next.get_rid()])
	var hit:=old.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<POLICY.MIN_NORMAL_Y or not _actual_body_fits(next,hit.position,[old.get_rid()],true):return false
	if not _review and not _actual_body_fits(next,visit.return_pad.floor,[old.get_rid()],true):return false
	if grouped:
		var encounter=_encounters.get(dungeon)
		if not is_instance_valid(encounter) or encounter.seats.get(slot)!=old or int(encounter.health.get(slot,0))<=0 or encounter.dead_seats.has(slot) or encounter.combat_falling.has(slot) or not _handoff_support(next,hit.position,old):return false
		if not controller.prepare_shared_actor_handoff(_main,_game,slot,old,next):return false
	_pending_handoff[slot]={"old":old.get_instance_id(),"new":next.get_instance_id(),"floor":hit.position,"key":_key(visit),"grouped":grouped,"frame":Engine.get_physics_frames()}
	return true

## Finish after the actual trusted host slot/body/NetCoop roster swap.
## A grouped transaction has bounded lifetime and exact sender identity.
## Before returning success the real room and guardian take the new body
## without re-admission, resetting injury, claims or visit tokens.
func confirm_actor_handoff(slot:int,new:CharacterBody3D)->bool:
	if not _host() or not _pending_handoff.has(slot) or not is_instance_valid(new):return false
	var prep:Dictionary=_pending_handoff[slot]
	var seat=_main.player(slot);var visit:Dictionary=controller.visits.active_visit(slot)
	if seat==null or seat.pet!=new or _game.wallet_owner(new)!=slot or new.get_instance_id()!=int(prep.new) or _key(visit)!=prep.key:return false
	var old=instance_from_id(int(prep.old)) as CharacterBody3D
	var grouped:bool=bool(prep.get("grouped",false))
	if grouped:
		var delta:Vector3=new.global_position-prep.floor
		var valid:bool=is_instance_valid(old) and controller._old_body_retired(old) and Engine.get_physics_frames()-int(prep.frame)<=3 and delta.is_finite() and Vector2(delta.x,delta.z).length()<=.15 and absf(delta.y)<=.50
		var excluded:Array[RID]=[]
		if is_instance_valid(old):excluded.append(old.get_rid())
		if not valid or not _actual_body_fits(new,prep.floor,excluded) or not _handoff_support(new,prep.floor,old) or not controller.confirm_shared_actor_handoff(_main,_game,slot,old,new):
			# After actual mutation only the exact prepared/admitted replacement
			# may use the normal prior-kettle recovery. A foreign/replaced body
			# cannot move or inherit a member. Caller confirms arrival later.
			if controller.failed_handoff_recovery_allowed(_main,slot,new) and not _needs_recovery.has(slot):_recover(slot,new)
			return false
		_actors[slot]=new.get_instance_id();_seen_actor[slot]=new.get_instance_id();_hazard_frames.erase(slot)
		# Same-frame held/stale B never leaks to the room or old NPC systems.
		new.last_interact_t=float(new.power_t);controller._seed_edge(slot,new);new.last_interact_t=float(new.power_t)-10.
	else:
		if new.global_position.distance_to(prep.floor)>.50:return false
		if is_instance_valid(old) and (old.controlled or (not old.roster_dormant and old.global_position.distance_to(_game.checkpoint_spawn_for(slot))>1.5)):return false
		var excluded:Array[RID]=[]
		if is_instance_valid(old):excluded.append(old.get_rid())
		if not _actual_body_fits(new,prep.floor,excluded):return false
		var encounter=_encounters.get(str(visit.dungeon))
		if not _review and (not is_instance_valid(encounter) or not encounter.update_seat(slot,new)):return false
		_actors[slot]=new.get_instance_id();_seen_actor[slot]=new.get_instance_id()
		controller._seed_edge(slot,new)
	_pending_handoff.erase(slot)
	return true

## Cancel only before native mutation. Timeout also cannot leave a
## long-lived immune actor; trusted host must recover exact replacement
## after mutation, or restore the original body and cancel.
func cancel_actor_handoff(slot:int,old:CharacterBody3D)->bool:
	if not is_instance_valid(old) or not _pending_handoff.has(slot) or _pending_handoff[slot].old!=old.get_instance_id():return false
	var seat=_main.player(slot)
	if seat==null or seat.pet!=old:return false
	if bool(_pending_handoff[slot].get("grouped",false)) and not controller.cancel_shared_actor_handoff(_main,slot,old):return false
	_pending_handoff.erase(slot);return true

func _physics_process(_dt:float)->void:
	if not _host():return
	for slot:int in _pending_handoff.keys():
		var prep:Dictionary=_pending_handoff[slot]
		if not bool(prep.get("grouped",false)) or Engine.get_physics_frames()-int(prep.frame)<=3:continue
		var seat=_main.player(slot)
		if seat==null or not is_instance_valid(seat.pet):continue
		if seat.pet.get_instance_id()==int(prep.old):cancel_actor_handoff(slot,seat.pet)
		elif not _needs_recovery.has(slot) and controller.failed_handoff_recovery_allowed(_main,slot,seat.pet):_recover(slot,seat.pet)

func before_seat_detach(slot:int)->bool:
	# Main must call before character replacement, leave or disconnect
	# destroys the actual body. If ordinary recovery is still pending,
	# defer disposal, preserve occupancy/old checkpoint, don't invent one.
	var active:Dictionary=controller.visits.active_visit(slot)
	var pending:Dictionary=controller.visits.pending_visit(slot)
	if active.is_empty() and pending.is_empty():return true
	var pl=_main.player(slot)
	if pl==null or not is_instance_valid(pl.pet):return false
	if not _needs_recovery.has(slot):_recover(slot,pl.pet)
	return confirm_kettle_recovery(slot)

func unmount_site(dungeon:String)->bool:
	if _owners.has(dungeon) or _mounting.has(dungeon) or not _mounted.has(dungeon) or not controller.unmount_if_clear(dungeon):return false
	var row:Dictionary=_mounted[dungeon];_mounted.erase(dungeon);_shared_rooms.erase(dungeon);_room_phase.erase(dungeon)
	if row.owned_room and is_instance_valid(row.room):row.room.queue_free()
	return true

## View-only lease, never global WorldEnvironment. Caller must provide
## audited render-layer separation including all exterior directionals,
## actual actor/cosmetic silhouettes and HUD order. Missing data suppresses
## effect. LAN guests get this from authenticated host state, not authority.
func _view_isolation_valid(room:Node3D,camera:Camera3D,mask:int,exterior_lights:Array[DirectionalLight3D])->bool:
	if not LIGHTING.exterior_isolation_valid(mask,exterior_lights):return false
	if not view_index.watch_room(room):return false
	for light in view_index.directionals():
		if light.get_world_3d()==camera.get_world_3d() and not room.is_ancestor_of(light) and not exterior_lights.has(light):return false
	if not _review:
		for mesh in view_index.room_nodes(room,"geometry"):
			if mesh.layers!=mask:return false
		for light in view_index.room_nodes(room,"lights"):
			if light.light_cull_mask!=mask:return false
	return true


func attach_view(slot:int,camera:Camera3D,viewport:Viewport,interior_mask:int,exterior_lights:Array[DirectionalLight3D],world_layer:int,hud_layer:int)->bool:
	if _views.has(slot) or world_layer>=hud_layer or not is_instance_valid(viewport) or not is_instance_valid(camera) or camera.get_viewport()!=viewport:return false
	var visit:Dictionary=controller.visits.active_visit(slot)
	if visit.is_empty():return false
	var room:=room_for(str(visit.dungeon))
	if not is_instance_valid(room) or not room.has_method("get_dungeon_camera_environment"):return false
	# The world owner's full isolation census is required; do not trust
	# a vacuous empty list in an actual campaign.
	if not _review and exterior_lights.is_empty():return false
	if not _view_isolation_valid(room,camera,interior_mask,exterior_lights):return false
	if not lighting.acquire(camera,room.get_dungeon_camera_environment(),interior_mask,exterior_lights):return false
	var fx:=BREATH.new();fx.layer=world_layer;viewport.add_child(fx);fx.set_enabled(true)
	_views[slot]={"camera":camera,"fx":fx,"dungeon":visit.dungeon,"mask":interior_mask,"exterior_lights":exterior_lights.duplicate()}
	return true

func update_view(slot:int,complete_actor_bounds:Array[AABB],all_visible_actor_bounds_confirmed:bool)->bool:
	var row:Dictionary=_views.get(slot,{})
	if row.is_empty():return false
	if not is_instance_valid(row.camera) or not is_instance_valid(row.fx):release_view(slot);return false
	var r:=room_for(str(row.dungeon))
	if not is_instance_valid(r) or not _view_isolation_valid(r,row.camera,row.mask,row.exterior_lights):
		release_view(slot);return false
	var rects:Array[Rect2]=[]
	if all_visible_actor_bounds_confirmed:rects=BREATH.projected_protection(row.camera,complete_actor_bounds)
	row.fx.set_visual_phase(float(_room_phase.get(row.dungeon,0.)))
	return row.fx.set_actor_protection(rects)

func tick_environment(delta:float)->void:
	if not is_finite(delta) or delta<0.:return
	for id:String in _owners:
		var seconds:=fposmod(float(_room_phase.get(id,0.))+delta,BREATH.CYCLE_SECONDS)
		_room_phase[id]=seconds
		var room:=room_for(id)
		if is_instance_valid(room) and room.has_method("set_dungeon_breath"):
			var p:Vector3=BREATH.sample_phase(seconds)
			room.set_dungeon_breath(p.x,1. if p.y<0. else 0.)

func release_view(slot:int)->void:
	var row:Dictionary=_views.get(slot,{})
	if row.is_empty():return
	if is_instance_valid(row.camera):lighting.release(row.camera)
	if is_instance_valid(row.fx):
		row.fx.set_enabled(false);row.fx.queue_free()
	_views.erase(slot)

func _exit_tree()->void:
	for slot:int in _views.keys():release_view(slot)
	lighting.release_all()
	view_index.stop()
