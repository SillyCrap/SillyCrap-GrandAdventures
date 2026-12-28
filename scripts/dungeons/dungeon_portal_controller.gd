extends RefCounted
## Future authoritative integration seam. Empty catalog means zero real
## portals mount. This prepares checked travel transactions for the host's
## authentic movement/network adapter; it does not itself move actors.
## No automatic Main activation or new reward RPC. Native authenticated
## interior pickup dispatch records the actual recovered tool in Game wallet.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const PORTAL:=preload("res://scripts/dungeons/shadow_portal.gd")
const TOOLS:=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")
const LEDGER:=preload("res://scripts/dungeons/dungeon_visit_ledger.gd")
var visits:=LEDGER.new()
var _mounted: Dictionary={}
# Seat-specific interaction timestamps prevent held/stale B and double
# use across multiple nearby gate endpoints. Actor changes reseed the edge.
var _seen_interaction: Dictionary={}
# Explicit opt-in vetted shared room modes. No campaign catalog
# activation here. Group generation is independent of player enter tokens.
var _shared_modes:Dictionary={}
var _room_groups:Dictionary={}
var _group_generation:int=0
var _shared_handoffs:Dictionary={} # host-authenticated transient same-seat transaction

const SHARED_ROOM_ALLOWLIST:=["hall_of_mirrors","cauldron_of_reincarnation","mountain_of_knives","dragon_kings_vault","weaver_maidens_loom"]

func enable_shared_hall(main:Node,dungeon:String)->bool:
	if dungeon!="hall_of_mirrors":return false
	return enable_shared_room(main,dungeon)

func enable_shared_room(main:Node,dungeon:String)->bool:
	if dungeon not in SHARED_ROOM_ALLOWLIST or not POLICY.live_host(main) or _mounted_live(dungeon).is_empty() or _shared_modes.has(dungeon):return false
	for slot:int in range(1,6):
		if visits.active_visit(slot).get("dungeon","")==dungeon or visits.pending_visit(slot).get("dungeon","")==dungeon:return false
	var room:Node3D=_mounted[dungeon].interior
	for method:String in ["begin_shared_group","abort_empty_shared_group","add_shared_member","shared_member_valid","remove_shared_member","shared_reward_eligible","shared_challenge_complete"]:
		if not room.has_method(method):return false
	_shared_modes[dungeon]=true
	return true

func is_shared_mode(dungeon:String)->bool:return _shared_modes.has(dungeon)

func shared_group_key_for(slot:int,actor:CharacterBody3D)->String:
	var visit:=visits.active_visit(slot)
	var dungeon:=str(visit.get("dungeon",""))
	var group:Dictionary=_room_groups.get(dungeon,{})
	if visit.is_empty() or not _shared_modes.has(dungeon) or group.is_empty() or not is_instance_valid(actor) or visit.site!=group.site:return ""
	var member:Dictionary=group.members.get(slot,{})
	if member.is_empty() or int(member.actor)!=actor.get_instance_id() or int(member.token)!=int(visit.get("visit_token",0)):return ""
	var mounted:=_mounted_live(dungeon)
	if mounted.is_empty() or int(group.room)!=mounted.interior.get_instance_id():return ""
	if not mounted.interior.shared_member_valid(group.key,slot,actor,int(member.token)):return ""
	return str(group.key)

func shared_group_snapshot(dungeon:String)->Dictionary:
	# Host inspection only; no client authority or mutation.
	return (_room_groups.get(dungeon,{}) as Dictionary).duplicate(true)

## Same numerical seat may never take another admitted actor's group
## identity. New spectators may explore a completed room, but their
## reward eligibility is frozen false at actual committed entry.
func shared_admission_allowed(dungeon:String,slot:int,actor:CharacterBody3D)->bool:
	if not _shared_modes.has(dungeon):return true
	if not is_instance_valid(actor):return false
	var group:Dictionary=_room_groups.get(dungeon,{})
	if group.is_empty():return true
	var mounted:=_mounted_live(dungeon)
	if mounted.is_empty() or int(group.room)!=mounted.interior.get_instance_id():return false
	var admitted:Dictionary=group.admitted.get(slot,{})
	return admitted.is_empty() or int(admitted.actor)==actor.get_instance_id()

func shared_reward_eligible_for(slot:int,actor:CharacterBody3D)->bool:
	var key:=shared_group_key_for(slot,actor)
	if key.is_empty():return false
	var visit:=visits.active_visit(slot)
	var group:Dictionary=_room_groups.get(str(visit.dungeon),{})
	var member:Dictionary=group.members.get(slot,{})
	return bool(member.get("reward_eligible",false)) and _mounted[str(visit.dungeon)].interior.shared_reward_eligible(key,slot,actor,int(visit.visit_token))

## Host-only ownership resolution; local=0, exact unique current admitted
## ENet peer>1, denied=-1. No RPC takes a seat/body supplied by a guest.
static func _handoff_sender(main:Node,slot:int,actor:CharacterBody3D)->int:
	if not POLICY.live_host(main) or not is_instance_valid(actor):return -1
	var seat=main.player(slot)
	if seat==null or seat.pet!=actor:return -1
	if not seat.remote:return 0 if POLICY.local_actor(main,slot)==actor else -1
	if not is_instance_valid(main.net):return -1
	var found:int=-1
	for id:Variant in main.net.guests:
		if POLICY.authenticated_remote_slot(main,int(id))==slot and POLICY.actor_for_admitted_remote(main,int(id))==actor:
			if found!=-1:return -1
			found=int(id)
	return found

static func _old_body_retired(old:CharacterBody3D)->bool:
	if not is_instance_valid(old) or old.controlled:return false
	if not old.is_inside_tree():return true
	# Pet.set_roster_dormant uses disabled process mode, hidden, and
	# CollisionObject3D's native remove mode. A visible companion or live
	# collider is NOT an acceptable old body even if its controlled flag fell.
	return old.roster_dormant and not old.visible and old.process_mode==Node.PROCESS_MODE_DISABLED and (old.disable_mode==CollisionObject3D.DISABLE_MODE_REMOVE or old.collision_layer==0)

func prepare_shared_actor_handoff(main:Node,game:Node,slot:int,old:CharacterBody3D,next:CharacterBody3D)->bool:
	if not POLICY.live_host(main) or not is_instance_valid(game) or game!=main.get_node_or_null("/root/Game") or _shared_handoffs.has(slot) or not is_instance_valid(next) or not next.is_inside_tree() or not main.is_ancestor_of(next) or next==old or not is_instance_valid(old):return false
	if not main.has_method("dungeon_handoff_candidate_allowed") or not bool(main.dungeon_handoff_candidate_allowed(slot,old,next)):return false
	if game.wallet_owner(old)!=slot or game.wallet_owner(next)!=0 or next.controlled or next.puppet or next.death_active or next.get_world_3d()!=old.get_world_3d():return false
	var sender:=_handoff_sender(main,slot,old)
	if sender<0:return false
	var visit:=visits.active_visit(slot);var dungeon:=str(visit.get("dungeon",""))
	var key:=shared_group_key_for(slot,old)
	if dungeon not in SHARED_ROOM_ALLOWLIST or key.is_empty() or not visits.pending_visit(slot).is_empty():return false
	var mounted:=_mounted_live(dungeon);var group:Dictionary=_room_groups.get(dungeon,{})
	if mounted.is_empty() or group.is_empty() or not mounted.interior.has_method("replace_shared_member") or not mounted.interior.has_method("remove_shared_member_identity"):return false
	var admitted:Dictionary=group.admitted.get(slot,{})
	if admitted.is_empty() or int(admitted.actor)!=old.get_instance_id():return false
	# Even an earlier departed seat's identity cannot be borrowed.
	for g:Dictionary in _room_groups.values():
		for id:int in g.admitted:
			if int(g.admitted[id].actor)==next.get_instance_id() and (g.key!=key or id!=slot):return false
	for existing:Dictionary in _shared_handoffs.values():
		if int(existing.old)==next.get_instance_id() or int(existing.new)==next.get_instance_id():return false
	for id:int in range(1,6):
		var other=main.player(id)
		if other!=null and other.pet==next:return false
	_shared_handoffs[slot]={"dungeon":dungeon,"key":key,"token":int(visit.visit_token),"old":old.get_instance_id(),"new":next.get_instance_id(),"sender":sender}
	return true

func cancel_shared_actor_handoff(main:Node,slot:int,old:CharacterBody3D)->bool:
	var row:Dictionary=_shared_handoffs.get(slot,{})
	if row.is_empty() or not is_instance_valid(old) or int(row.old)!=old.get_instance_id() or _handoff_sender(main,slot,old)!=int(row.sender):return false
	_shared_handoffs.erase(slot);return true

func confirm_shared_actor_handoff(main:Node,game:Node,slot:int,old:CharacterBody3D,next:CharacterBody3D)->bool:
	var tx:Dictionary=_shared_handoffs.get(slot,{})
	if tx.is_empty() or not is_instance_valid(next) or not is_instance_valid(old) or int(tx.old)!=old.get_instance_id() or int(tx.new)!=next.get_instance_id() or not _old_body_retired(old):return false
	if not is_instance_valid(game) or game!=main.get_node_or_null("/root/Game") or game.wallet_owner(next)!=slot or _handoff_sender(main,slot,next)!=int(tx.sender):return false
	for id:int in range(1,6):
		var other=main.player(id)
		if id!=slot and other!=null and other.pet==next:return false
	for g:Dictionary in _room_groups.values():
		for id:int in g.admitted:
			if int(g.admitted[id].actor)==next.get_instance_id() and (g.key!=tx.key or id!=slot):return false
	var visit:=visits.active_visit(slot)
	if visit.is_empty() or int(visit.visit_token)!=int(tx.token) or visit.dungeon!=tx.dungeon or shared_group_key_for(slot,old)!=str(tx.key):return false
	var group:Dictionary=_room_groups.get(str(tx.dungeon),{})
	var mounted:=_mounted_live(str(tx.dungeon))
	if group.is_empty() or mounted.is_empty() or not group.admitted.has(slot) or int(group.admitted[slot].actor)!=int(tx.old):return false
	# Native room validates the same token and transfers the actual guard,
	# health, target and member only. No fresh admission, claim or receipt.
	if not mounted.interior.replace_shared_member(tx.key,slot,old,next,int(tx.token)):return false
	group.members[slot].actor=next.get_instance_id()
	group.admitted[slot].actor=next.get_instance_id()
	_shared_handoffs.erase(slot);_seed_edge(slot,next)
	return true

func failed_handoff_recovery_allowed(main:Node,slot:int,next:CharacterBody3D)->bool:
	var tx:Dictionary=_shared_handoffs.get(slot,{})
	if tx.is_empty() or not is_instance_valid(next) or int(tx.new)!=next.get_instance_id() or _handoff_sender(main,slot,next)!=int(tx.sender):return false
	var old=instance_from_id(int(tx.old)) as CharacterBody3D
	return not is_instance_valid(old) or _old_body_retired(old)

## Recovery of a failed *prepared* native swap. Exact new canonical body
## must physically reach the original ordinary kettle; only then remove
## the old original binding. No transfer of eligibility or claim.
func _recover_failed_handoff(main:Node,game:Node,slot:int,seat,prior:Dictionary,checkpoint:Vector3)->bool:
	var tx:Dictionary=_shared_handoffs.get(slot,{})
	if tx.is_empty() or prior.is_empty() or not is_instance_valid(seat.pet) or seat.pet.get_instance_id()!=int(tx.new) or game.wallet_owner(seat.pet)!=slot or prior.dungeon!=tx.dungeon or int(prior.visit_token)!=int(tx.token) or not checkpoint.is_equal_approx(prior.surface_checkpoint):return false
	if bool(seat.remote)!=(int(tx.sender)>1):return false
	if seat.remote:
		var net=main.net
		if not is_instance_valid(net) or not net.guests.has(int(tx.sender)) or bool(net.guests[int(tx.sender)].get("blocked",true)) or int(net.guests[int(tx.sender)].get("slot",0))!=slot or not net.quest_remote_owner(slot,seat.pet):return false
	var old=instance_from_id(int(tx.old)) as CharacterBody3D
	if is_instance_valid(old) and not _old_body_retired(old):return false
	var group:Dictionary=_room_groups.get(str(tx.dungeon),{})
	var mounted:=_mounted_live(str(tx.dungeon))
	if group.is_empty() or mounted.is_empty() or group.key!=tx.key or not group.members.has(slot) or int(group.members[slot].actor)!=int(tx.old) or int(group.members[slot].token)!=int(tx.token):return false
	if not mounted.interior.remove_shared_member_identity(tx.key,slot,int(tx.old),int(tx.token)):return false
	group.members.erase(slot)
	if group.members.is_empty():_room_groups.erase(str(tx.dungeon))
	_shared_handoffs.erase(slot)
	return visits.clear_after_native_recovery(slot,checkpoint)

func _join_shared_group(slot:int,actor:CharacterBody3D,visit:Dictionary)->bool:
	var dungeon:=str(visit.dungeon);var mounted:=_mounted_live(dungeon)
	if mounted.is_empty() or not _shared_modes.has(dungeon) or int(visit.get("visit_token",0))<=0 or not shared_admission_allowed(dungeon,slot,actor):return false
	var room:Node3D=mounted.interior
	var group:Dictionary=_room_groups.get(dungeon,{})
	var created:=group.is_empty()
	if created:
		_group_generation+=1
		# Prefix deliberately distinct from individual dungeon:site:token.
		var key:="shared:"+dungeon+":"+str(mounted.site)+":"+str(room.get_instance_id())+":"+str(_group_generation)
		if not room.begin_shared_group(key):return false
		group={"key":key,"site":mounted.site,"room":room.get_instance_id(),"members":{},"admitted":{}}
	elif group.site!=mounted.site or int(group.room)!=room.get_instance_id():return false
	if group.members.has(slot):return false
	var admitted:Dictionary=group.admitted.get(slot,{})
	var reward_eligible:bool=bool(admitted.reward_eligible) if not admitted.is_empty() else not room.shared_challenge_complete(group.key)
	group.members[slot]={"actor":actor.get_instance_id(),"token":int(visit.visit_token),"reward_eligible":reward_eligible}
	_room_groups[dungeon]=group
	if not room.add_shared_member(group.key,slot,actor,int(visit.visit_token),reward_eligible):
		group.members.erase(slot)
		# First member entry may fail representation. Keep room fail-closed;
		# actual original-kettle recovery must precede any post-failure retry.
		if group.members.is_empty():
			_room_groups.erase(dungeon)
			if room.has_method("abort_empty_shared_group"):room.abort_empty_shared_group(group.key)
		return false
	if not group.admitted.has(slot):group.admitted[slot]={"actor":actor.get_instance_id(),"initial_token":int(visit.visit_token),"reward_eligible":reward_eligible}
	return true

func _drop_shared_group_member(slot:int,actor:CharacterBody3D,visit:Dictionary)->bool:
	var dungeon:=str(visit.get("dungeon",""))
	if not _shared_modes.has(dungeon):return true
	var group:Dictionary=_room_groups.get(dungeon,{})
	if group.is_empty():return true # admission failed before binding; normal recovery
	var member:Dictionary=group.members.get(slot,{})
	if member.is_empty():return true
	if not is_instance_valid(actor) or int(member.actor)!=actor.get_instance_id() or int(member.token)!=int(visit.get("visit_token",0)):return false
	var mounted:=_mounted_live(dungeon)
	if mounted.is_empty() or int(group.room)!=mounted.interior.get_instance_id():return false
	if not mounted.interior.remove_shared_member(group.key,slot,actor,int(member.token)):return false
	group.members.erase(slot)
	if group.members.is_empty():_room_groups.erase(dungeon)
	return true



static func _anchor(root:Node3D,path:String)->Node3D:
	if not is_instance_valid(root) or not root.is_inside_tree() or path.is_empty():return null
	var np:=NodePath(path)
	if np.is_absolute():return null
	var value:=root.get_node_or_null(np) as Node3D
	if not is_instance_valid(value) or value==root or not root.is_ancestor_of(value):return null
	return value

static func _opening(site:Dictionary)->Vector2:
	var opening:Variant=site.get("aperture",PORTAL.DEFAULT_APERTURE)
	return opening if opening is Vector2 else Vector2.ZERO

## Only a catalog-approved authored site with a complete genuine
## interior PackedScene, real anchor nodes and clear native surfaces can
## mount. The caller must keep the interior hidden from ordinary routes.
## Scene resources are not loaded or placed on the caller's guess.
## Canonical transient combat identity derives solely from the host's
## committed native entry transaction. Never persist or take from RPC.
static func combat_visit_key(visit:Dictionary)->String:
	if not visit.get("visit_token") is int or int(visit.visit_token)<=0:return ""
	var dungeon:=str(visit.get("dungeon",""));var site:=str(visit.get("site",""))
	if not CATALOG.has_id(dungeon) or site.is_empty():return ""
	return dungeon+":"+site+":"+str(visit.visit_token)

func mount_approved(main:Node,dungeon:String,surface_root:Node3D,interior_root:Node3D)->bool:
	if not POLICY.live_host(main) or _mounted.has(dungeon) or not CATALOG.scene_ready(dungeon):return false
	var site:=CATALOG.approved_site(dungeon)
	if not is_instance_valid(surface_root) or not is_instance_valid(interior_root) or not surface_root.is_inside_tree() or not interior_root.is_inside_tree():return false
	if surface_root==interior_root or surface_root.get_world_3d()!=interior_root.get_world_3d() or interior_root.scene_file_path!=str(site.interior_scene):return false
	if not main.is_ancestor_of(surface_root) or not main.is_ancestor_of(interior_root):return false
	if not interior_root.has_method("require_campaign_combat") or not interior_root.has_method("campaign_combat_reward_ready"):return false
	var gate:=_anchor(surface_root,str(site.surface_gate_path))
	var return_marker:=_anchor(surface_root,str(site.surface_return_path))
	var entry_marker:=_anchor(interior_root,str(site.interior_entry_path))
	var exit_gate:=_anchor(interior_root,str(site.interior_exit_path))
	if gate==null or return_marker==null or entry_marker==null or exit_gate==null:return false
	var opening:=_opening(site)
	var return_pad:=POLICY.inspect_landing(return_marker)
	var entry_pad:=POLICY.inspect_landing(entry_marker)
	if not POLICY.face_clear(gate,return_pad,opening) or not POLICY.face_clear(exit_gate,entry_pad,opening):return false
	var entrance:=PORTAL.new()
	var exit_portal:=PORTAL.new()
	if not entrance.configure(dungeon,opening) or not exit_portal.configure(dungeon,opening):
		entrance.free();exit_portal.free();return false
	# A mounted campaign room is never an isolated visual-only preview.
	interior_root.require_campaign_combat()
	gate.add_child(entrance);exit_gate.add_child(exit_portal)
	_mounted[dungeon]={"site":str(site.site_id),"interior":interior_root,"gate":gate,"return_marker":return_marker,"entry_marker":entry_marker,"exit_gate":exit_gate,"opening":opening,"entrance":entrance,"exit_portal":exit_portal}
	for slot:int in range(1,6):
		var p=main.player(slot)
		if p!=null and is_instance_valid(p.pet):_seed_edge(slot,p.pet)
	return true

func _seed_edge(slot:int,p:CharacterBody3D)->void:
	_seen_interaction[slot]={"actor_id":p.get_instance_id(),"time":float(p.last_interact_t)}

func _fresh_edge(slot:int,p:CharacterBody3D)->bool:
	if not "last_interact_t" in p:return false
	var current:=float(p.last_interact_t)
	if not is_finite(current):return false
	var seen:Dictionary=_seen_interaction.get(slot,{})
	if seen.is_empty() or int(seen.actor_id)!=p.get_instance_id():
		_seed_edge(slot,p);return false
	if current<=float(seen.time):return false
	_seed_edge(slot,p)
	return true

func _mounted_live(dungeon:String)->Dictionary:
	if not CATALOG.scene_ready(dungeon):return {}
	var row:Dictionary=_mounted.get(dungeon,{})
	if row.is_empty() or str(row.site)!=str(CATALOG.approved_site(dungeon).get("site_id","")):return {}
	for k:String in ["gate","return_marker","entry_marker","exit_gate","entrance","exit_portal","interior"]:
		if not is_instance_valid(row.get(k)) or not row[k].is_inside_tree():return {}
	return row

## Future dispatcher calls these only after native local B/interact, or
## from the actual authenticated host input sender. No arbitrary client
## slot, dungeon reward, target position or checkpoint is accepted.
func prepare_local(main:Node,game:Node,dungeon:String,slot:int)->Dictionary:
	var p:=POLICY.local_actor(main,slot)
	return _prepare(main,game,dungeon,slot,p) if p!=null else {}

func prepare_remote(main:Node,game:Node,dungeon:String,authenticated_sender:int)->Dictionary:
	var slot:=POLICY.authenticated_remote_slot(main,authenticated_sender)
	var p:=POLICY.actor_for_admitted_remote(main,authenticated_sender)
	return _prepare(main,game,dungeon,slot,p) if slot>0 and p!=null else {}

func _prepare(main:Node,game:Node,dungeon:String,slot:int,p:CharacterBody3D)->Dictionary:
	var row:=_mounted_live(dungeon)
	if row.is_empty() or not POLICY.live_host(main) or not is_instance_valid(game) or game!=main.get_node_or_null("/root/Game") or not game.has_method("checkpoint_for"):return {}
	var current:Dictionary=visits.active_visit(slot)
	var going_in:=current.is_empty()
	if not going_in and (current.dungeon!=dungeon or current.site!=row.site):return {}
	if not going_in and _shared_modes.has(dungeon) and shared_group_key_for(slot,p).is_empty():return {}
	if going_in and _shared_modes.has(dungeon) and not shared_admission_allowed(dungeon,slot,p):return {}
	if _shared_handoffs.has(slot) or not visits.pending_visit(slot).is_empty():return {}
	var portal:Node3D=row.gate if going_in else row.exit_gate
	if not POLICY.in_front(portal,p,row.opening) or not _fresh_edge(slot,p):return {}
	var from_pad:=POLICY.inspect_landing(row.return_marker,[p.get_rid()])
	var to_pad:=POLICY.inspect_landing(row.entry_marker,[p.get_rid()])
	if not POLICY.face_clear(row.gate,from_pad,row.opening,[p.get_rid()]) or not POLICY.face_clear(row.exit_gate,to_pad,row.opening,[p.get_rid()]):return {}
	var checkpoint:Vector3=game.checkpoint_for(slot)
	if going_in:return visits.enter_prepare(slot,dungeon,row.site,p.get_instance_id(),to_pad,from_pad,checkpoint)
	return visits.exit_prepare(slot,dungeon,row.site,p.get_instance_id(),from_pad,checkpoint)

## Native gameplay input dispatch: no public receipt RPC, no caller-supplied
## reward or actor. Call portal prepare/return first; only if no travel was
## accepted may the same deliberate input reach the occupied interior.
func interact_local(main:Node,game:Node,slot:int)->String:
	var actor:=POLICY.local_actor(main,slot)
	return _interact_inside(main,game,slot,actor) if actor!=null else ""

func interact_remote(main:Node,game:Node,authenticated_sender:int)->String:
	var slot:=POLICY.authenticated_remote_slot(main,authenticated_sender)
	var actor:=POLICY.actor_for_admitted_remote(main,authenticated_sender)
	return _interact_inside(main,game,slot,actor) if slot>0 and actor!=null else ""

func _interact_inside(main:Node,game:Node,slot:int,actor:CharacterBody3D)->String:
	if not POLICY.live_host(main) or game!=main.get_node_or_null("/root/Game") or not is_instance_valid(game) or not "jui_conversions" in game:return ""
	if not game.has_method("wallet_owner") or game.wallet_owner(actor)!=slot:return ""
	var visit:=visits.active_visit(slot)
	if visit.is_empty() or _shared_handoffs.has(slot) or not visits.pending_visit(slot).is_empty():return ""
	if not game.checkpoint_for(slot).is_equal_approx(visit.surface_checkpoint):return ""
	var dungeon:String=visit.dungeon
	var row:=_mounted_live(dungeon)
	if row.is_empty() or row.site!=visit.site:return ""
	var interior:Node3D=row.interior
	if not interior.has_method("interact") or actor.get_world_3d()!=interior.get_world_3d() or not actor.is_on_floor() or not _fresh_edge(slot,actor):return ""
	var key:=shared_group_key_for(slot,actor) if _shared_modes.has(dungeon) else combat_visit_key(visit)
	if key.is_empty() or not interior.has_method("require_campaign_combat") or not interior.has_method("campaign_combat_reward_ready"):return ""
	# Sticky strict mode before puzzle or final pickup interaction. This
	# does not block ordinary lever/mirror/bell turns while guards live.
	interior.require_campaign_combat(key)
	# Only genuine scene interaction code knows puzzle/arena completion,
	# proximity, line of sight, floor and the physical asset's pickup.
	var result:Variant=interior.interact(slot,actor)
	if not result is String:return ""
	var tool:=TOOLS.tool_for(dungeon,result)
	if tool.is_empty():return result
	# Physical scene pickup already enforced combat before hiding its
	# tool. Defense-in-depth: a preview or stale visit cannot authorize
	# inventory even if a scene emits a recognized receipt string.
	if _shared_modes.has(dungeon) and not shared_reward_eligible_for(slot,actor):return ""
	if not interior.campaign_combat_reward_ready(slot,actor,key):return ""
	if game.jui_conversions.collect_dungeon_tool(slot,dungeon,result):
		if game.has_signal("wallet_changed"):game.wallet_changed.emit(slot)
		return result
	# The same authored item can be examined after a replay; permanent
	# carried/delivered state never duplicates or reopens the tool.
	return "tool_already_acquired"

## Called after the native transport moved the SAME actor on the host.
## Actual position/checkpoint must match the prepared transaction before
## the visit publishes a discovery/return. No tool or recipe grant.
func confirm_native_arrival(main:Node,game:Node,slot:int,token:int)->bool:
	if not POLICY.live_host(main) or not is_instance_valid(game) or game!=main.get_node_or_null("/root/Game"):return false
	var seat=main.player(slot)
	if seat==null or seat.leaving or not is_instance_valid(seat.pet):return false
	var prior:=visits.active_visit(slot)
	var pending:=visits.pending_visit(slot)
	if not prior.is_empty() and _shared_modes.has(str(prior.dungeon)) and shared_group_key_for(slot,seat.pet).is_empty():return false
	if not visits.commit_arrival(slot,token,seat.pet.get_instance_id(),seat.pet.global_position,game.checkpoint_for(slot)):return false
	var active:=visits.active_visit(slot)
	if _shared_modes.has(str(pending.get("dungeon",""))):
		if not active.is_empty():return _join_shared_group(slot,seat.pet,active)
		return _drop_shared_group_member(slot,seat.pet,prior)
	if not active.is_empty():
		var row:=_mounted_live(str(active.dungeon))
		if not row.is_empty() and row.interior.has_method("require_campaign_combat"):
			row.interior.require_campaign_combat(combat_visit_key(active))
	return true

## A failed/aborted visit never makes an interior position an ordinary
## checkpoint. The future native recovery caller must use Game's existing
## per-seat pad and verify the actor is actually there before clearing.
func confirm_native_checkpoint_recovery(main:Node,game:Node,slot:int)->bool:
	if not POLICY.live_host(main) or not is_instance_valid(game) or game!=main.get_node_or_null("/root/Game") or not game.has_method("checkpoint_spawn_for"):return false
	var seat=main.player(slot)
	if seat==null or not is_instance_valid(seat.pet):return false
	var pad:Vector3=game.checkpoint_spawn_for(slot)
	var checkpoint:Vector3=game.checkpoint_for(slot)
	if not pad.is_finite() or not checkpoint.is_finite():return false
	var actual:Vector3=seat.pet.global_position
	if not actual.is_finite() or Vector2(actual.x-pad.x,actual.z-pad.z).length()>1.0 or absf(actual.y-pad.y)>1.5:return false
	var prior:=visits.active_visit(slot)
	if _shared_handoffs.has(slot):
		var tx:Dictionary=_shared_handoffs[slot]
		if seat.pet.get_instance_id()==int(tx.new):return _recover_failed_handoff(main,game,slot,seat,prior,checkpoint)
		if seat.pet.get_instance_id()!=int(tx.old):return false
		_shared_handoffs.erase(slot)
	if not visits.clear_after_native_recovery(slot,checkpoint):return false
	return _drop_shared_group_member(slot,seat.pet,prior)

## Never stream an occupied site away. The actual host streaming owner is
## responsible for recovery before unloading live interior/portal nodes.
func unmount_if_clear(dungeon:String)->bool:
	if not _mounted.has(dungeon) or _room_groups.has(dungeon):return false
	for slot:int in range(1,6):
		if visits.active_visit(slot).get("dungeon","")==dungeon or visits.pending_visit(slot).get("dungeon","")==dungeon:return false
	var row:Dictionary=_mounted[dungeon]
	for key:String in ["entrance","exit_portal"]:
		if is_instance_valid(row.get(key)):row[key].queue_free()
	_mounted.erase(dungeon);_shared_modes.erase(dungeon)
	return true
