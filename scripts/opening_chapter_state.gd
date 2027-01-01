extends RefCounted
## Shared local opening chapter. Only owner-approved beginning is in scope.
## Actual world producer/cinematics are separate, not a fake progression from
## first-discovery, save loading, regional snow clears or NPC text alone.
const ROUTE := preload("res://scripts/opening_chapter_route.gd")
const VERSION := 1
const DORMANT := "not_started"
const LEGACY := "legacy_unenrolled"
const AMBUSH := "initial_ambush"
const QUEEN := "meet_queen"
const MAYOR := "meet_mayor"
const JOURNEY := "walk_to_cave"
const REVEAL := "cave_reveal"
const COMPLETE := "opening_complete"
const EARLY_CAVE := "early_cave_theft"
const STAGES := [DORMANT,LEGACY,AMBUSH,QUEEN,MAYOR,JOURNEY,REVEAL,COMPLETE]
const MAX_SAMPLE_SPEED := 55.
const MAX_SAMPLE_DT := .15
signal changed(stage: String, route_leg: int)

var _stage := DORMANT
var _early_cave_seen:=false
# 0: still in town, 1: genuine town exit, 2: came to real cave mouth.
# Cave tunnel proof is deliberately ephemeral after a checkpoint load.
var _route_leg := 0
var _serial := 0
var _claim := {}
var _motion := {}
var _town_seen := false
var _mouth_approach_seen := false
var _cave_next := 0
var _ambush_outside := false
var _ambush_entry_ready := false
var _certified_world: WeakRef
var _certified_director: WeakRef
var _source_pending_world:WeakRef
var _source_pending_owner:WeakRef

func stage() -> String:return _stage
func route_leg() -> int:return _route_leg
func complete() -> bool:return _stage==COMPLETE
func enrolled() -> bool:return _stage not in [DORMANT,LEGACY]

func objective() -> String:
	match _stage:
		AMBUSH:return "Get through Jade Valley’s gate street."
		QUEEN:return "Enter Jade Valley and meet the Queen Bee."
		MAYOR:return "Meet Mayor Chuanshan in Jade Valley."
		JOURNEY:return "Travel with the group to the Queen's cave."
		REVEAL:return "Take in the Queen's cave."
		COMPLETE:return "Opening chapter complete."
	return ""

## Read-only physical compass destination. Use the same certified opening
## authority and surveyed route as the actual actors, never a new map pin.
## No target while a restored chapter is waiting for genuine world/cast
## readiness. This does not claim, advance, move or spawn anything.
func guide_point(main, game) -> Vector3:
	if not _offline_playing(main) or not world_certified(main) or not enrolled() or complete():
		return Vector3.INF
	var p = _owner(main,game)
	if p==null:
		return Vector3.INF
	match _stage:
		AMBUSH:
			var at := ROUTE.AMBUSH_BOUNDS.get_center()
			return Vector3(at.x,ROUTE.TOWN_HEIGHT,at.y)
		QUEEN,MAYOR:
			var who := "Queen Bee" if _stage==QUEEN else "Mayor Chuanshan"
			var actor = main.folk.by_name.get(who) if main.folk else null
			if _canonical_actor(main,actor,_stage) and actor.is_inside_tree() and not actor.is_queued_for_deletion():
				return actor.global_position
		JOURNEY:
			if _route_leg==2:
				# The actual tunnel proof is ephemeral after reload/respawn.
				# Point to its next required crossing, not through the rock to
				# the far overlook.
				return ROUTE.CAVE_TRACE[clampi(_cave_next,0,ROUTE.CAVE_TRACE.size()-1)]
			var start := 0 if _route_leg==0 else ROUTE.ESCORT_WEST_GATE_INDEX
			var end := ROUTE.ESCORT_WEST_GATE_INDEX if _route_leg==0 else ROUTE.ESCORT_MOUTH_INDEX
			# A reload/checkpoint can erase the ephemeral travel proof.
			# Lead back through the gate or cave approach first, rather
			# than leave the needle stranded at an unearned milestone.
			if _route_leg==0 and not _town_seen and not ROUTE.town(p.global_position):
				var gate:Vector3=ROUTE.ESCORT_TO_CAVE[ROUTE.ESCORT_WEST_GATE_INDEX]
				return ROUTE.ESCORT_TO_CAVE[ROUTE.ESCORT_WEST_GATE_INDEX-2] if p.global_position.distance_to(gate)<7. else gate
			if _route_leg==1 and not _mouth_approach_seen:end=ROUTE.ESCORT_MOUTH_INDEX-1
			var best := start
			var distance := INF
			for i in range(start,end+1):
				var d:float=p.global_position.distance_squared_to(ROUTE.ESCORT_TO_CAVE[i])
				if d<distance:
					best=i;distance=d
			# Rejoin the road at its nearest authored point if far away;
			# advance one waypoint only when actually near that road.
			if distance<49.:
				best=mini(best+1,end)
			return ROUTE.ESCORT_TO_CAVE[best]
		REVEAL:
			return ROUTE.CAVE_OVERLOOK
	return Vector3.INF

func _change(value: String, leg := 0) -> void:
	_stage=value;_route_leg=leg
	_claim.clear()
	_reset_motion()
	changed.emit(_stage,_route_leg)

func reset() -> void:
	_source_pending_world=null;_source_pending_owner=null
	_early_cave_seen=false
	_clear_certificate()
	_serial+=1
	_change(DORMANT)

func _clear_certificate() -> void:
	_certified_world=null
	_certified_director=null

## A later required cast/presentation gate failed. Never erase saved
## stage/route progress, but revoke all ephemeral world/claim authority.
func invalidate_world_certificate() -> void:
	_clear_certificate()
	_claim.clear()
	_reset_motion()

## Certify the genuine assembled Main and its dedicated opening producer.
## Not saved; a restored unfinished chapter rechecks this world.
func certify_ambush(main, director) -> bool:
	_clear_certificate()
	if not is_instance_valid(main) or main.guest or (main.net!=null and main.net.mode not in [0,1]):return false
	if not _authored_director(main,director) or not director.has_method("preflight_actual_world"):return false
	if not director.preflight_actual_world():return false
	_certified_world=weakref(main)
	_certified_director=weakref(director)
	return true

func world_certified(main) -> bool:
	if not is_instance_valid(main) or _certified_world==null or _certified_director==null:return false
	var d=_certified_director.get_ref()
	return _certified_world.get_ref()==main and _authored_director(main,d)

# Explicit source-only pending startup. This enrolls the actual first
# objective with NO physical ambush or cast certificate, no claims,
# rewards or fake progress. Existing normal title path is untouched.
func pending_native_source(main,owner=null)->bool:
	if _source_pending_world==null or _source_pending_owner==null or not is_instance_valid(main) or _source_pending_world.get_ref()!=main or _stage!=AMBUSH or not is_instance_valid(main.level) or not is_instance_valid(main.level.valley):return false
	var actual=_source_pending_owner.get_ref()
	return is_instance_valid(actual) and (owner==null or actual==owner) and actual==main.level.valley.cold_jade_qa and actual.runtime_allowed()

func begin_pending_native_source(main,owner,fresh:bool)->bool:
	if not is_instance_valid(main) or main.is_playing() or main.guest or not is_instance_valid(main.level) or not is_instance_valid(main.level.valley):return false
	if not is_instance_valid(owner) or owner!=main.level.valley.cold_jade_qa or not owner.runtime_allowed() or owner.state!=owner.State.COLD or not is_instance_valid(main.world_stream_host) or not main.world_stream_host.admitted:return false
	if OS.has_feature("template"):
		var permit:RefCounted=main.world_stream_host.verified_package
		if permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd" or permit.bound_region_binding("jade").is_empty() or not permit.bound_region_selection().get("opening_pending_ok",false):return false
	elif not OS.is_debug_build() or not "--qa-cold-jade-owner" in OS.get_cmdline_user_args():return false
	if main.net!=null and main.net.mode!=0:
		if main.net.mode!=main.net.Mode.HOST or not owner._lan_connected(main):return false
	if (fresh and _stage!=DORMANT) or (not fresh and (_stage!=AMBUSH or _route_leg!=0 or _early_cave_seen)):return false
	_clear_certificate();_source_pending_world=weakref(main);_source_pending_owner=weakref(owner)
	if fresh:_change(AMBUSH)
	return true

func finish_pending_native_source(main,owner)->bool:
	if not pending_native_source(main,owner) or not world_certified(main) or not is_instance_valid(owner) or owner.state!=owner.State.MOUNTING:return false
	_source_pending_world=null;_source_pending_owner=null
	return true

## Explicit fresh title adventure only; old slots are never silently enrolled.
func begin_new_adventure() -> bool:
	if _stage!=DORMANT or _certified_world==null or not world_certified(_certified_world.get_ref()):return false
	_change(AMBUSH)
	return true

func save_state() -> Dictionary:
	var data:Dictionary={"version":VERSION,"stage":_stage,"route_leg":_route_leg}
	if _early_cave_seen:data["early_cave_seen"]=true
	return data

func restore(data: Variant) -> void:
	_source_pending_world=null;_source_pending_owner=null
	_early_cave_seen=false
	_clear_certificate()
	_serial+=1
	# Legacy and malformed saves do not pretend the new chapter was completed,
	# and do not force a late-game save back into the opening.
	if not data is Dictionary:
		_change(LEGACY)
		return
	var version: Variant = data.get("version")
	if not (version is int or version is float) or not is_finite(float(version)) or float(version)!=float(VERSION):
		_change(LEGACY)
		return
	var s: Variant=data.get("stage")
	var l: Variant=data.get("route_leg",0)
	if not s is String or s not in STAGES or not (l is int or l is float) or not is_finite(float(l)) or float(l) not in [0.,1.,2.]:
		_change(LEGACY)
		return
	if s!=JOURNEY and int(l)!=0:
		_change(LEGACY)
		return
	_early_cave_seen=data.get("early_cave_seen",false) is bool and data.get("early_cave_seen",false)
	_change(s,int(l))

func _offline_playing(main) -> bool:
	return is_instance_valid(main) and main.is_playing() and not main.guest and (main.net==null or main.net.mode in [0,1])

func _owner(main, game, for_claim := false):
	if not _offline_playing(main):return null
	var pl=main.player(1)
	if pl==null or pl.slot!=1 or pl.leaving or pl.remote or not is_instance_valid(pl.pet):return null
	var p=pl.pet
	if not p is CharacterBody3D or not p.controlled or p.puppet or game.wallet_owner(p)!=1:return null
	if for_claim and (p.menu_input_blocked or not p.can_return_to_checkpoint() or p.get("dozing")==true or main.get("in_cutscene")==true or not p.is_on_floor()):
		return null
	return p

func _same_world(main) -> bool:
	return _offline_playing(main) and int(_claim.get("world",0))==main.get_instance_id()

func _new_claim(main, kind: String, p) -> int:
	_serial+=1
	_claim={"token":_serial,"world":main.get_instance_id(),"kind":kind,"seat_actor":p.get_instance_id()}
	return _serial

func _matches(main, token: int, kind: String) -> bool:
	return token>0 and _same_world(main) and int(_claim.get("token",0))==token and _claim.get("kind","")==kind

func abort(main, token: int) -> bool:
	if not _same_world(main) or int(_claim.get("token",0))!=token:return false
	if _claim.get("kind","")==AMBUSH:_ambush_entry_ready=false
	_claim.clear()
	return true

func _authored_director(main, director) -> bool:
	return is_instance_valid(director) and main.get_node_or_null("OpeningStoryAmbush")==director and director.is_in_group("opening_story_ambush_director")

func _real_pack(main, director, pack: Array, defeated: bool) -> bool:
	if not _authored_director(main,director) or pack.size()!=3:return false
	var ids := {}
	var leaders:=0
	for enemy in pack:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or not enemy is CharacterBody3D or not enemy.get_script() or enemy.get_script().resource_path!="res://scripts/snow_enemy.gd" or enemy.controller!=director or enemy.zone_id!=ROUTE.AMBUSH_ID:
			return false
		if ids.has(enemy.get_instance_id()):return false
		ids[enemy.get_instance_id()]=true
		if enemy.commander:leaders+=1
		if defeated:
			if enemy.life!=0 or enemy.hits_taken<enemy.maximum_life:return false
		else:
			if enemy.life<=0 or enemy.hits_taken!=0 or not ROUTE.ambush(enemy.global_position,4.) or not ROUTE.away_from_checkpoints(enemy.global_position,main.level):
				return false
	return leaders==1

func can_start_ambush(main, game) -> bool:
	if not world_certified(main) or _stage!=AMBUSH or not _ambush_entry_ready or not _claim.is_empty():return false
	var p=_owner(main,game,true)
	return p!=null and is_instance_valid(main.level.home) and ROUTE.ambush(p.global_position) and ROUTE.away_from_checkpoints(p.global_position,main.level)

## Called after the dedicated producer has actually made the real opening
## pack and independently surveyed safe terrain/clearance. Never call from
## either preexisting reusable high-mountain snow zone.
func begin_ambush(main, game, director, pack: Array) -> int:
	if _stage!=AMBUSH:return 0
	# Defensive stale attempt cleanup if the producer freed its old pack on
	# retreat before delivering its explicit abort callback.
	if _claim.get("kind","")==AMBUSH:
		for old in _claim.get("members",[]):
			if not is_instance_valid(old) or old.is_queued_for_deletion():
				_claim.clear()
				break
	if not can_start_ambush(main,game):return 0
	var p=_owner(main,game,true)
	if not _real_pack(main,director,pack,false):return 0
	var token:=_new_claim(main,AMBUSH,p)
	_claim.director=director.get_instance_id()
	_claim.members=pack.duplicate()
	_ambush_entry_ready=false
	return token

## An actual complete fight earns story progress. P1 leads the encounter
## from its entrance; if another active local seat lands the final ram after
## P1 respawns, the full party clear still counts. Partial retreat, vanished
## actors, old generation or regional cooldown never do.
func complete_ambush(main, game, director, token: int) -> bool:
	if _stage!=AMBUSH or not _matches(main,token,AMBUSH) or _owner(main,game)==null:return false
	if not is_instance_valid(director) or director.get_instance_id()!=_claim.director:return false
	if not _real_pack(main,director,_claim.members,true):return false
	_change(QUEEN)
	return true

## One optional early story glimpse, never a honey reward or normal chapter
## step. Only the authoritative real Main and certified opening can claim it.
func early_cave_eligible(main,game)->bool:
	if _early_cave_seen or _stage not in [AMBUSH,QUEEN] or not _claim.is_empty() or not world_certified(main):return false
	var p=_owner(main,game,true)
	if p==null or p.has_meta("dev_encounter_practice") or not ROUTE.near(p.global_position,ROUTE.CAVE_OVERLOOK,4.8,1.8):return false
	if not is_instance_valid(main.level) or not is_instance_valid(main.level.valley):return false
	var cave=main.level.valley.cave_chamber
	return is_instance_valid(cave) and is_instance_valid(cave.hall) and is_instance_valid(cave.hall.get_node_or_null("WaxThrone"))

func begin_early_cave(main,game,director)->int:
	if not early_cave_eligible(main,game) or main.get_node_or_null("OpeningCinematics")!=director:return 0
	return _new_claim(main,EARLY_CAVE,_owner(main,game,true))

func complete_early_cave(main,game,director,token:int)->bool:
	if _early_cave_seen or _stage not in [AMBUSH,QUEEN] or not _matches(main,token,EARLY_CAVE) or main.get_node_or_null("OpeningCinematics")!=director:return false
	var p=_owner(main,game)
	if p==null or p.get_instance_id()!=int(_claim.seat_actor):return false
	_early_cave_seen=true;_claim.clear()
	changed.emit(_stage,_route_leg)
	return true

func _canonical_actor(main, actor, beat: String) -> bool:
	if not is_instance_valid(actor) or not actor is Node3D or not actor.get_script() or actor.get_script().resource_path!="res://scripts/npc.gd" or not main.folk:return false
	if beat in [QUEEN,REVEAL]:
		return main.folk.by_name.get("Queen Bee")==actor and actor.role=="queenbee" and actor.char_name=="Queen Bee" and actor.authentic_visual_available()
	if beat==MAYOR:
		# Actual owner-source importer/rig must set this ID, never the old
		# generic ram Mayor Ping. The named 3D source is now being verified.
		return main.folk.by_name.get("Mayor Chuanshan")==actor and actor.char_name=="Mayor Chuanshan" and actor.role=="mayor_chuanshan" and actor.get_meta("owner_source_id","")=="mayor_chuanshan" and actor.authentic_visual_available()
	return false

func _in_scene_region(main, p, actor, beat: String) -> bool:
	if beat==QUEEN:
		return ROUTE.queen_gate(p.global_position) and ROUTE.queen_gate(actor.global_position) and ROUTE.near(p.global_position,actor.global_position,ROUTE.QUEEN_GATE_RADIUS,2.5)
	if beat==MAYOR:
		return ROUTE.near(p.global_position,ROUTE.MAYOR_ANCHOR,5.,3.) and ROUTE.near(actor.global_position,ROUTE.MAYOR_ANCHOR,5.,3.)
	if beat==REVEAL:
		# P1 physically reaches the source overlook; both canonical story
		# actors have actually reached this cave staging area.
		var mayor = main.folk.by_name.get("Mayor Chuanshan") if main.folk else null
		return ROUTE.near(p.global_position,ROUTE.CAVE_OVERLOOK,6.,4.) and ROUTE.near(actor.global_position,ROUTE.CAVE_OVERLOOK,8.,4.5) and _canonical_actor(main,mayor,MAYOR) and ROUTE.near(mayor.global_position,ROUTE.CAVE_OVERLOOK,8.,4.5)
	return false

## Short scenes acquire a separate identity token. The future presentation
## controller stages the actual actor and optional daughter before claiming,
## releases camera/input on cancellation, then calls complete_scene only
## after all authored beats for this scene (or explicit user skip).
func scene_claimed(beat:String)->bool:
	return not _claim.is_empty() and _claim.get("kind","")==beat

func begin_scene(main, game, actor, beat: String) -> int:
	if not world_certified(main) or beat not in [QUEEN,MAYOR,REVEAL] or _stage!=beat or not _claim.is_empty():return 0
	var p=_owner(main,game,true)
	if p==null or not _canonical_actor(main,actor,beat) or not _in_scene_region(main,p,actor,beat):return 0
	var token:=_new_claim(main,beat,p)
	_claim.presenter=actor.get_instance_id()
	return token

func complete_scene(main, game, actor, beat: String, token: int) -> bool:
	if _stage!=beat or not _matches(main,token,beat):return false
	var p=_owner(main,game)
	if p==null or p.get_instance_id()!=_claim.seat_actor or not _canonical_actor(main,actor,beat) or actor.get_instance_id()!=_claim.presenter or not _in_scene_region(main,p,actor,beat):return false
	match beat:
		QUEEN:_change(MAYOR)
		MAYOR:_change(JOURNEY)
		REVEAL:_change(COMPLETE)
		_:return false
	return true

func _reset_motion() -> void:
	_motion.clear();_town_seen=false;_mouth_approach_seen=false;_cave_next=0
	_ambush_outside=false;_ambush_entry_ready=false

func _respawned(actor_id: int) -> void:
	if _motion.get("actor",0)==actor_id:_reset_motion()
	if _claim.get("seat_actor",0)==actor_id and _claim.get("kind","") in [QUEEN,MAYOR,REVEAL,EARLY_CAVE]:
		_claim.clear()

func _route_milestone(leg: int) -> void:
	_route_leg=leg
	changed.emit(_stage,_route_leg)

## Actual P1 physics observation only; future chapter director calls once
## per physics tick. Grounded route proof, independent of atlas discovery.
## No teleport, ferry, NPC follower or another player's checkpoint counts.
func observe(main, game, dt: float) -> void:
	if not _offline_playing(main) or not world_certified(main):
		_claim.clear();_reset_motion();return
	var playing_owner=_owner(main,game)
	if playing_owner==null:
		_reset_motion()
		if _claim.get("kind","") in [QUEEN,MAYOR,REVEAL,EARLY_CAVE]:_claim.clear()
		return
	if playing_owner.has_meta("dev_encounter_practice"):return
	var actor_id:int=playing_owner.get_instance_id()
	var reset_track:=_respawned.bind(actor_id)
	if playing_owner.has_signal("respawned") and not playing_owner.respawned.is_connected(reset_track):
		playing_owner.respawned.connect(reset_track)
	if not _claim.is_empty() and _claim.get("kind","") in [QUEEN,MAYOR,REVEAL,EARLY_CAVE] and _claim.get("seat_actor",0)!=actor_id:
		_claim.clear()
	if _claim.get("kind","")==AMBUSH:
		for old in _claim.get("members",[]):
			if not is_instance_valid(old) or old.is_queued_for_deletion():
				_claim.clear();_ambush_entry_ready=false
				break
	if _stage not in [AMBUSH,JOURNEY]:return
	if not is_finite(dt) or dt<=0. or dt>MAX_SAMPLE_DT or not playing_owner.can_return_to_checkpoint() or playing_owner.menu_input_blocked or playing_owner.get("dozing")==true or main.get("in_cutscene")==true or not playing_owner.global_position.is_finite():
		_reset_motion();return
	if _stage==AMBUSH:
		_record_ambush_motion(main.get_instance_id(),actor_id,playing_owner.global_position,playing_owner.is_on_floor(),dt)
	else:_record_motion(main.get_instance_id(),actor_id,playing_owner.global_position,playing_owner.is_on_floor(),dt)

func _record_ambush_motion(world: int, actor_id: int, at: Vector3, grounded: bool, dt: float) -> void:
	if _motion.is_empty() or _motion.world!=world or _motion.actor!=actor_id or at.distance_to(_motion.last)>MAX_SAMPLE_SPEED*dt+.12:
		_reset_motion()
		_motion={"world":world,"actor":actor_id,"last":at}
	_motion.last=at
	if not ROUTE.ambush(at):
		if grounded:_ambush_outside=true
		_ambush_entry_ready=false
	elif grounded and _ambush_outside:
		_ambush_entry_ready=true
		_ambush_outside=false

func _record_motion(world: int, actor_id: int, at: Vector3, grounded: bool, dt: float) -> void:
	if _motion.is_empty() or _motion.world!=world or _motion.actor!=actor_id or at.distance_to(_motion.last)>MAX_SAMPLE_SPEED*dt+.12:
		_reset_motion()
		_motion={"world":world,"actor":actor_id,"last":at,"distance":0.}
	var delta:float=at.distance_to(_motion.last)
	_motion.last=at;_motion.distance+=delta
	if not grounded:return
	if _route_leg==0:
		if ROUTE.town(at):
			_town_seen=true
		elif _town_seen and not ROUTE.town(at,2.) and _motion.distance>=18.:
			_route_milestone(1)
	if _route_leg==1:
		if ROUTE.near(at,ROUTE.CAVE_APPROACH,5.,2.5):_mouth_approach_seen=true
		if _mouth_approach_seen and ROUTE.near(at,ROUTE.CAVE_MOUTH,4.,2.5) and _motion.distance>=4.:
			_route_milestone(2)
	if _route_leg==2:
		if _cave_next<ROUTE.CAVE_TRACE.size() and ROUTE.near(at,ROUTE.CAVE_TRACE[_cave_next],4.2,3.0):
			_cave_next+=1
			if _cave_next==ROUTE.CAVE_TRACE.size():
				_change(REVEAL)

