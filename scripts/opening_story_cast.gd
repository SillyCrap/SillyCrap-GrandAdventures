extends Node3D
## Canonical opening story cast. Owns the one existing Queen and, only after
## verified source import, the canonical Mayor. The cinematic director owns
## shots/dialogue and chapter owns progression; this only stages/walks actors.
const ROUTE := preload("res://scripts/opening_chapter_route.gd")
const STATE := preload("res://scripts/opening_chapter_state.gd")
const QUEEN_ID := "Queen Bee"
const MAYOR_ID := "Mayor Chuanshan"
const STORY_KEYS := ["opening_story_target","opening_story_speed","opening_story_floor"]
signal escort_waypoint(actor_name: String, at: Vector3, index: int)
var main
var chapter
var game
var blocker := ""
var _stage_seen := ""
var _saved := {}
var _jobs := {}
var _prepared := false
var _queen_gate_goal:=Vector3.INF
var _queen_waiting_hidden:=false
var _queen_handoff_staged:=false

static func install(main_) -> Node3D:
	var existing=main_.get_node_or_null("OpeningStoryCast")
	if existing:return existing
	var script: Script = load("res://scripts/opening_story_cast.gd")
	var c: Node3D = script.new()
	c.name="OpeningStoryCast";c.main=main_;c.game=main_.get_node("/root/Game");c.chapter=c.game.opening_chapter
	main_.add_child(c)
	return c

func _offline() -> bool:
	return is_instance_valid(main) and not main.guest and (main.net==null or main.net.mode in [0,1])

func _actor(who: String):
	if not is_instance_valid(main) or not is_instance_valid(main.folk):return null
	var a=main.folk.by_name.get(who)
	if not is_instance_valid(a) or not a is CharacterBody3D or not a.get_script() or a.get_script().resource_path!="res://scripts/npc.gd" or not a.authentic_visual_available():return null
	if who==QUEEN_ID:
		return a if a.role=="queenbee" and a.char_name==QUEEN_ID else null
	if who==MAYOR_ID:
		return a if a.role=="mayor_chuanshan" and a.char_name==MAYOR_ID and a.get_meta("owner_source_id","")=="mayor_chuanshan" else null
	return null

func _queen():return _actor(QUEEN_ID)
func _mayor():return _actor(MAYOR_ID)

## Fresh title selection can check this before enrolling the chapter.
## Do not enroll a fresh chapter without both authentic presenters.
func can_prepare_fresh() -> bool:
	if not _offline() or main.is_playing() or not chapter.world_certified(main):return false
	var q=_queen();var m=_mayor()
	return q!=null and m!=null and _safe_near(q,ROUTE.QUEEN_ANCHOR).is_finite() and _safe_near(m,ROUTE.MAYOR_ANCHOR).is_finite()

## Before actual player cameras reveal the new/load-selected adventure.
## Never relocate an actor during an already visible play session.
func prepare_before_play() -> bool:
	return _prepare_actual_cast(false)

func prepare_after_pending_native(owner)->bool:
	if not is_instance_valid(owner) or not chapter.pending_native_source(main,owner) or owner.state!=owner.State.MOUNTING or not owner._cast_screened(main):return false
	return _prepare_actual_cast(true)

func abort_pending_native_source()->void:
	for entry in _saved.values():
		if is_instance_valid(entry.actor):_release_actor(entry.actor,true)
	_jobs.clear();_saved.clear();_prepared=false;_queen_waiting_hidden=false;_queen_handoff_staged=false

func _prepare_actual_cast(late:bool)->bool:
	if not _offline() or main.is_playing()!=late:return false
	_stage_seen=""
	_prepared=false
	_queen_waiting_hidden=false
	_queen_handoff_staged=false
	_jobs.clear()
	var stage: String=chapter.stage()
	if not chapter.enrolled():return true
	if not chapter.world_certified(main):
		blocker="Opening route cannot be certified in this world.";return false
	var queen=_queen()
	if queen==null:
		blocker="The real Queen is unavailable.";return false
	var mayor=_mayor()
	if mayor==null and stage!=STATE.COMPLETE:
		blocker="Authentic Mayor model is unavailable.";return false
	var q_at:Vector3=ROUTE.QUEEN_ANCHOR
	var m_at:Vector3=ROUTE.MAYOR_ANCHOR
	match stage:
		STATE.MAYOR:q_at=_mayor_queen_spot()
		STATE.JOURNEY:
			var index:=_resume_index()
			q_at=ROUTE.ESCORT_TO_CAVE[index]+Vector3(-1.,0,0)
			m_at=ROUTE.ESCORT_TO_CAVE[index]+Vector3(1.,0,0)
		STATE.REVEAL:
			q_at=_queen_overlook();m_at=_mayor_overlook()
		STATE.COMPLETE:
			# Source Folk already puts her at the Wax Throne; no fabricated
			# replay of a completed scene. Mayor remains at chapter end.
			if mayor!=null and _stage_actor(mayor,_mayor_overlook()):_release_actor(mayor,true)
			_prepared=true
			return true
	# Validate both destinations before touching either actor; do not
	# strand the Queen if another actor's anchor was blocked.
	var q_floor:=_safe_near(queen,q_at)
	var m_floor:=_safe_near(mayor,m_at) if mayor!=null else Vector3.INF
	if not q_floor.is_finite():
		blocker="Queen stage anchor is not physically clear.";return false
	if mayor!=null and not m_floor.is_finite():
		blocker="Mayor stage anchor is not physically clear.";return false
	_place_actor(queen,q_floor)
	if stage in [STATE.AMBUSH,STATE.QUEEN]:
		# The Queen waits out of sight until the actual three-enemy victory.
		queen.hide();_queen_waiting_hidden=true
	if mayor!=null:_place_actor(mayor,m_floor)
	_prepared=true
	return true

func _resume_index() -> int:
	match chapter.route_leg():
		1:return ROUTE.ESCORT_WEST_GATE_INDEX
		2:return ROUTE.ESCORT_MOUTH_INDEX
	return 0

func _mayor_queen_spot() -> Vector3:return ROUTE.MAYOR_ANCHOR+Vector3(-1.3,0.,.3)
func _queen_overlook() -> Vector3:return ROUTE.CAVE_OVERLOOK+Vector3(-1.4,0.,-.2)
func _mayor_overlook() -> Vector3:return ROUTE.CAVE_OVERLOOK+Vector3(1.5,0.,.3)

func _claim_actor(a) -> void:
	var id:int=a.get_instance_id()
	if _saved.has(id):return
	_saved[id]={"actor":a,"home":a.home,"target":a.target,"roam":a.roam,"layer":a.collision_layer,"floor_layers":a.platform_floor_layers,"wall_layers":a.platform_wall_layers,"exceptions":[]}
	# Story escort does not block the player's narrow route; the actor's
	# collision mask is unchanged, so still physically hits world geometry.
	a.collision_layer=0
	a.platform_floor_layers=0;a.platform_wall_layers=0
	_sync_seat_exceptions(a)
	a.listening_to=null
	a.roam=0.
	a.velocity=Vector3.ZERO

func _party_bodies()->Array:
	var out:Array=[]
	for seat in main.players:
		if is_instance_valid(seat.pet) and not out.has(seat.pet):out.append(seat.pet)
	# The canonical autonomous buddy is a genuine physical party body even
	# when it has no dedicated player seat. Keep opening movers clear of it
	# using the same reversible per-actor exceptions, not global collision.
	for property in ["stiffles","larry"]:
		if not property in main:continue
		var p=main.get(property)
		if is_instance_valid(p) and not p.roster_dormant and not p.puppet and not out.has(p):out.append(p)
	return out

func _sync_seat_exceptions(a) -> void:
	var prior:Dictionary=_saved.get(a.get_instance_id(),{})
	if prior.is_empty():return
	for p in _party_bodies():
		if is_instance_valid(p) and p is PhysicsBody3D and p not in a.get_collision_exceptions():
			a.add_collision_exception_with(p);prior.exceptions.append(p)

func _release_actor(a, keep_here := false) -> void:
	if not is_instance_valid(a):return
	var id:int=a.get_instance_id()
	for k in STORY_KEYS:a.extra.erase(k)
	if not _saved.has(id):return
	var prior:Dictionary=_saved[id]
	if keep_here:
		var hover:=float(a.extra.get("hover",.55)) if a.gait=="hover" else 0.
		a.home=a.global_position-Vector3.UP*hover;a.target=a.home;a.roam=.65
	else:
		a.home=prior.home;a.target=prior.target;a.roam=prior.roam
	a.collision_layer=prior.layer
	a.platform_floor_layers=prior.floor_layers;a.platform_wall_layers=prior.wall_layers
	for p in prior.exceptions:
		if is_instance_valid(p):a.remove_collision_exception_with(p)
	_saved.erase(id)

func _excluded(a) -> Array[RID]:
	var out:Array[RID]=[]
	if is_instance_valid(a):out.append(a.get_rid())
	for p in _party_bodies():
		if is_instance_valid(p) and p is CollisionObject3D:out.append(p.get_rid())
	for cast in [_queen(),_mayor()]:
		if is_instance_valid(cast) and not out.has(cast.get_rid()):out.append(cast.get_rid())
	return out

## Exact source waypoints and actual current terrain. Never select a roof,
## bridge above the requested floor, scenery collider, or wildly different
## elevation. Runtime ray+body clearance is mandatory even with known route.
func _floor(a, desired: Vector3, room := true) -> Vector3:
	if not desired.is_finite() or not is_inside_tree():return Vector3.INF
	var q:=PhysicsRayQueryParameters3D.create(desired+Vector3.UP*1.65,desired-Vector3.UP*2.0,1,_excluded(a))
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y<.78 or absf(hit.position.y-desired.y)>1.45:return Vector3.INF
	var at:Vector3=hit.position
	if not room:return at
	var radius:=clampf(float(a.height)*.28,.12,.80)
	var height_:float=maxf(float(a.height),radius*2.)
	var shape:=CapsuleShape3D.new();shape.radius=radius;shape.height=height_
	var check:=PhysicsShapeQueryParameters3D.new()
	check.shape=shape;check.collision_mask=1;check.exclude=_excluded(a)
	var hover:=float(a.extra.get("hover",.55)) if a.gait=="hover" else 0.
	check.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(height_*.5+.07+hover))
	if not get_world_3d().direct_space_state.intersect_shape(check,1).is_empty():return Vector3.INF
	return at

## On the authentic cave descent a narrow 79-degree triangle edge sits
## between two ordinary walkable surfaces. A centre-only ray can call
## the moving body's support invalid even when its real capsule spans
## the edge. Accept two opposite physical support rays inside its footprint
## only for existing moving actors; destination and staging remain strict.
func _local_support(a, desired:Vector3)->Vector3:
	var center:=_floor(a,desired,false)
	if center.is_finite() or a.gait=="hover":return center
	var radius:=clampf(float(a.height)*.23,.10,.40)
	for axis in [Vector3.RIGHT,Vector3.FORWARD]:
		var one:=_floor(a,desired+axis*radius,false)
		var two:=_floor(a,desired-axis*radius,false)
		if one.is_finite() and two.is_finite() and absf(one.y-two.y)<.35 and absf(one.y-desired.y)<.45 and absf(two.y-desired.y)<.45:
			return one if absf(one.y-desired.y)<absf(two.y-desired.y) else two
	return Vector3.INF

func _safe_near(a, desired: Vector3) -> Vector3:
	for off in [Vector2.ZERO,Vector2(.65,0),Vector2(-.65,0),Vector2(0,.65),Vector2(0,-.65),Vector2(1.15,0),Vector2(-1.15,0)]:
		var p:=desired+Vector3(off.x,0,off.y)
		var at:=_floor(a,p,true)
		if at.is_finite():return at
	return Vector3.INF

func _stage_actor(a, desired: Vector3) -> bool:
	var at:=_safe_near(a,desired)
	if not at.is_finite():return false
	_place_actor(a,at)
	return true

func _place_actor(a,at:Vector3) -> void:
	_claim_actor(a)
	a.home=at;a.target=at;a.velocity=Vector3.ZERO;a.state="idle"
	a.global_position=at+Vector3.UP*(float(a.extra.get("hover",.55)) if a.gait=="hover" else .035)
	a.reset_physics_interpolation()
	_direct(a,at,at.y,0.)

func _direct(a, to: Vector3, floor_y: float, speed_: float) -> void:
	_claim_actor(a)
	_sync_seat_exceptions(a)
	a.extra["opening_story_target"]=to
	a.extra["opening_story_floor"]=floor_y
	a.extra["opening_story_speed"]=speed_

func _hold(a) -> void:
	if not is_instance_valid(a):return
	var hover:=float(a.extra.get("hover",.55)) if a.gait=="hover" else 0.
	var ground:=_floor(a,a.global_position-Vector3.UP*hover,false)
	_direct(a,a.global_position,ground.y if ground.is_finite() else a.global_position.y-hover,0.)

func _add_job(a, path: Array, first := 0, wait_for_player := true) -> void:
	if not is_instance_valid(a) or path.is_empty():return
	_claim_actor(a)
	_jobs[a.get_instance_id()]={"actor":a,"path":path.duplicate(),"next":clampi(first,0,path.size()-1),"target":Vector3.INF,
		"done":false,"wait_player":wait_for_player,"last":a.global_position,"stall":0.,"retry":0.,"blocked_time":0.,"elapsed":0.,"yield_target":Vector3.INF,"yield_elapsed":0.}

func _nearest_waypoint(path: Array, at: Vector3) -> int:
	var best:=INF;var index:=0
	for i in path.size():
		var d:float=at.distance_squared_to(path[i])
		if d<best:best=d;index=i
	return index

## Reconstruct only a genuinely missing mover. Do not send it to a
## previously crossed nearby waypoint when its forward segment is clear.
func _forward_waypoint(path:Array, at:Vector3)->int:
	var index:=_nearest_waypoint(path,at)
	if index+1<path.size():
		var start:Vector3=path[index]
		var toward:Vector3=(path[index+1]-start).slide(Vector3.UP)
		if toward.length()>.05 and ((at-start).dot(toward.normalized())>.55 or ROUTE.near(at,start,.72,1.65)):
			return index+1
	return index

func _apply_stage(stage: String) -> void:
	var q=_queen();var m=_mayor()
	# The player's legitimate cave arrival changes chapter authority, not
	# the physical escort route. Existing movers may be behind on a ledge:
	# rebuilding from the nearest waypoint can send them BACK uphill and
	# strand them at a seam. Keep their exact ordered jobs until arrival.
	if stage==STATE.REVEAL and _stage_seen==STATE.JOURNEY:
		_stage_seen=stage
		# Do not reset valid movers. If a job is genuinely missing, create
		# only that canonical actor's job from a forward route position.
		var canonical_ids: Array[int]=[]
		for actor in [q,m]:
			if is_instance_valid(actor):canonical_ids.append(actor.get_instance_id())
		for id in _jobs.keys():
			if id not in canonical_ids:
				var prior=_jobs[id].actor
				if is_instance_valid(prior):_release_actor(prior,true)
				_jobs.erase(id)
		for actor in [q,m]:
			if not is_instance_valid(actor) or _jobs.has(actor.get_instance_id()):continue
			var path:=ROUTE.ESCORT_TO_CAVE.duplicate()
			path[-1]=_queen_overlook() if actor==q else _mayor_overlook()
			_add_job(actor,path,_forward_waypoint(path,actor.global_position),true)
		if q==null or m==null:blocker="The actual opening cast is not available."
		return
	_stage_seen=stage;_jobs.clear();blocker="";_queen_gate_goal=Vector3.INF
	if not chapter.enrolled():return
	if not _prepared and stage!=STATE.COMPLETE:
		# Do not surprise a playing player with a visible teleport; title
		# integration must explicitly prepare authored actor placements.
		blocker="Opening cast was not prepared before play.";return
	match stage:
		STATE.AMBUSH,STATE.QUEEN:
			if q!=null:_hold(q)
			if m!=null:_hold(m)
		STATE.MAYOR:
			if q!=null:
				# A restored MAYOR stage was already safely staged beside the
				# Mayor before play. Do not send her back to the distant gate
				# and make scene readiness fail while P1 approaches the Mayor.
				if ROUTE.near(q.global_position,_mayor_queen_spot(),2.2,2.5):
					_hold(q)
				else:
					var path:=ROUTE.ESCORT_TO_MAYOR.duplicate();path[-1]=_mayor_queen_spot()
					# After entrance conversation, return via the actual junction
					# before following the known MarketStreet route to the Mayor.
					if not ROUTE.near(q.global_position,ROUTE.QUEEN_ANCHOR,2.,2.5):
						path.push_front(ROUTE.QUEEN_GATE_JUNCTION)
					_add_job(q,path,0,false)
			if m!=null:_hold(m)
			else:blocker="Waiting for the authentic Mayor model."
		STATE.JOURNEY,STATE.REVEAL:
			if q==null or m==null:
				blocker="The actual opening cast is not available.";return
			var qpath:=ROUTE.ESCORT_TO_CAVE.duplicate();qpath[-1]=_queen_overlook()
			var mpath:=ROUTE.ESCORT_TO_CAVE.duplicate();mpath[-1]=_mayor_overlook()
			_add_job(q,qpath,_nearest_waypoint(qpath,q.global_position),true)
			_add_job(m,mpath,_nearest_waypoint(mpath,m.global_position),true)
		STATE.COMPLETE:
			# Queen returns naturally along the tested hall bridge after the
			# short final reveal, preserving her original source home/rig.
			if q!=null and _saved.has(q.get_instance_id()) and ROUTE.near(q.global_position,ROUTE.CAVE_OVERLOOK,9.,5.) and is_instance_valid(main.level.valley):
				var nest:Vector3=main.level.valley.nest
				var path: Array=[Vector3(-182.4,-49.45,-183.5),Vector3(-180.4,-49.4,-183.4),Vector3(-179.8,-49.5,-187.),
					Vector3(-179.8,-50.9,-195.3),Vector3(-179.8,-50.6,-205.9),Vector3(-181.,nest.y-.9,-208.6)]
				_add_job(q,path,0,false)
			if m!=null and _saved.has(m.get_instance_id()):_release_actor(m,true)

## A stationary hero can otherwise deadlock a real escort forever: the
## Queen is near the hero, has a clear route ahead, but the old hold rule
## never released. Select an actual short supported sidestep away from
## the party and then resume the unchanged authored destination.
func _yield_point(a, p:Node3D, target:Vector3, floor_at:Vector3)->Vector3:
	var forward:Vector3=(target-a.global_position).slide(Vector3.UP).normalized()
	if forward.length_squared()<.5:return Vector3.INF
	var side:=forward.cross(Vector3.UP).normalized()
	if side.dot((p.global_position-a.global_position).slide(Vector3.UP))>0.:side=-side
	var others:=_party_bodies()
	for direction in [side,-side]:
		for distance in [1.25,1.7]:
			var step:Vector3=direction*distance
			# Both sample points must have real nearby ground and body room.
			var mid:=_floor(a,floor_at+step*.5,true)
			var end:=_floor(a,floor_at+step,true)
			if not mid.is_finite() or not end.is_finite() or absf(mid.y-floor_at.y)>.38 or absf(end.y-mid.y)>.38:continue
			var clear:=true
			for party in others:
				if not is_instance_valid(party) or not party.is_visible_in_tree():continue
				var from_party:Vector3=(party.global_position-a.global_position).slide(Vector3.UP)
				# Move away from any immediately neighbouring body; don't
				# force a cast face through a controlled or autonomous pet.
				if from_party.length()<1.1 and step.dot(from_party)>0.01:clear=false;break
				if Vector2(end.x-party.global_position.x,end.z-party.global_position.z).length()<1.15:clear=false;break
			if clear:return end
	return Vector3.INF

func _step_job(job: Dictionary, p: Node3D, dt: float) -> void:
	var a=job.actor
	if not is_instance_valid(a) or job.done:return
	job.elapsed+=dt
	if _stage_seen==STATE.COMPLETE and job.elapsed>=45.:
		job.done=true;_release_actor(a,true);return
	if job.retry>0.:
		job.blocked_time+=dt
		if _stage_seen==STATE.COMPLETE and job.blocked_time>15.:
			# A completed chapter must never keep a distant NPC under story
			# control indefinitely if a later terrain change blocks the return.
			job.done=true;_release_actor(a,true);return
		job.retry=maxf(0.,job.retry-dt);_hold(a);return
	if job.next>=job.path.size():job.done=true;_hold(a);return
	if job.wait_player and is_instance_valid(p):
		var p_index:=_nearest_waypoint(job.path,p.global_position)
		if job.next>p_index+2 and a.global_position.distance_to(p.global_position)>16.:
			_hold(a);return
	if not (job.target as Vector3).is_finite():
		job.target=_safe_near(a,job.path[job.next])
		if not (job.target as Vector3).is_finite():
			blocker="Story route point needs clearance: "+str(job.path[job.next])
			job.retry=.75;_hold(a);return
	var target:Vector3=job.target
	var hover:=float(a.extra.get("hover",.55)) if a.gait=="hover" else 0.
	var local_floor:=_local_support(a,a.global_position-Vector3.UP*hover)
	if not local_floor.is_finite():
		blocker="Story actor has no verified supporting floor."
		job.retry=.75;_hold(a);return
	var yield_at:Vector3=job.get("yield_target",Vector3.INF)
	if yield_at.is_finite():
		job.yield_elapsed+=dt
		if ROUTE.near(a.global_position,yield_at,.35,1.65) or job.yield_elapsed>2.2:
			job.yield_target=Vector3.INF;job.yield_elapsed=0.
		else:
			_direct(a,yield_at,local_floor.y,2.0);return
	# Remain nonblocking, even when a stationary hero is right in the
	# authored route. Give a real side step priority over indefinite hold.
	if is_instance_valid(p) and a.global_position.distance_to(p.global_position)<.95 and (target-a.global_position).dot(p.global_position-a.global_position)>0.:
		job.yield_target=_yield_point(a,p,target,local_floor);job.yield_elapsed=0.
		if (job.yield_target as Vector3).is_finite():_direct(a,job.yield_target,local_floor.y,2.0)
		else:job.retry=.35;_hold(a)
		return
	if ROUTE.near(a.global_position,target,.72,1.65):
		escort_waypoint.emit(a.char_name,target,job.next)
		job.next+=1;job.target=Vector3.INF;job.stall=0.
		if job.next>=job.path.size():
			job.done=true;_hold(a)
			if _stage_seen==STATE.COMPLETE and a.role=="queenbee":_release_actor(a)
		return
	if a.global_position.distance_to(job.last)>.10:
		job.last=a.global_position;job.stall=0.;job.blocked_time=0.
	else:job.stall+=dt
	if job.stall>5.:
		# Fail closed/retry the physical point; never jump the actor ahead
		# or move a player to mask an obstruction.
		blocker="Story actor stalled at "+str(target)
		job.retry=1.;job.stall=0.;job.target=Vector3.INF;_hold(a);return
	blocker=""
	_direct(a,target,local_floor.y,2.8 if a.gait=="hover" else 2.5)

func ready_for_scene(beat: String) -> bool:
	if not _offline() or not chapter.world_certified(main) or not main.is_playing() or chapter.stage()!=beat or not _prepared:return false
	var q=_queen();var m=_mayor()
	match beat:
		STATE.QUEEN:
			var pl=main.player(1)
			return q!=null and _queen_handoff_staged and pl!=null and not pl.remote and not pl.leaving and is_instance_valid(pl.pet) and ROUTE.queen_gate(pl.pet.global_position) and ROUTE.queen_gate(q.global_position) and ROUTE.near(q.global_position,pl.pet.global_position,ROUTE.QUEEN_GATE_RADIUS,2.5)
		STATE.MAYOR:
			return q!=null and m!=null and ROUTE.near(q.global_position,_mayor_queen_spot(),2.2,2.5) and ROUTE.near(m.global_position,ROUTE.MAYOR_ANCHOR,2.,2.5)
		STATE.REVEAL:
			return q!=null and m!=null and ROUTE.near(q.global_position,_queen_overlook(),2.2,2.5) and ROUTE.near(m.global_position,_mayor_overlook(),2.2,2.5)
	return false

## The canonical Queen stays hidden from title entry through the actual
## enemy fight. At the current grounded hero's gate position, stage her
## on actual walkable, empty support, preferably outside the gameplay lens.
## A local cinematic cover conceals staging before any cast is revealed.
func stage_queen_handoff(p:Node3D,cam:Camera3D)->bool:
	if _queen_handoff_staged:return true
	var q=_queen()
	if q==null or not _queen_waiting_hidden or not _prepared or chapter.stage()!=STATE.QUEEN or not ROUTE.queen_gate(p.global_position) or not p.is_on_floor():return false
	var forward:=Vector3.RIGHT
	if is_instance_valid(cam):forward=(-cam.global_basis.z).slide(Vector3.UP).normalized()
	var offsets: Array[Vector3]=[Vector3(3.2,0,-.4),Vector3(-3.2,0,-.4),Vector3(2.5,0,1.2),Vector3(-2.5,0,1.2),Vector3(2.2,0,-1.4),Vector3(-2.2,0,-1.4), -forward*3.]
	var fallback:=Vector3.INF
	for offset in offsets:
		var at:=_floor(q,p.global_position+offset,true)
		if not at.is_finite() or not ROUTE.queen_gate(at) or not ROUTE.near(at,p.global_position,4.4,1.2):continue
		if _party_bodies().any(func(other):return other.global_position.distance_to(at)<1.6):continue
		if main.folk.all.any(func(other):return is_instance_valid(other) and other!=q and other.visible and other.global_position.distance_to(at)<1.25):continue
		if not fallback.is_finite():fallback=at
		if not is_instance_valid(cam) or not cam.is_position_in_frustum(at+Vector3.UP*.7):
			fallback=at;break
	if not fallback.is_finite():return false
	_jobs.erase(q.get_instance_id())
	_place_actor(q,fallback)
	_queen_handoff_staged=true
	return true

func reveal_queen_handoff()->void:
	if not _queen_handoff_staged or not _queen_waiting_hidden:return
	var q=_queen()
	if q!=null:q.show()
	_queen_waiting_hidden=false

## Recovery only after an interrupted scene. The first victory never
## waits for the old gate-road walk. A visible Queen can retry naturally.
func _approach_queen_gate(p:Node3D)->void:
	var q=_queen()
	if q==null:return
	if chapter.scene_claimed(STATE.QUEEN) or not ROUTE.queen_gate(p.global_position) or not p.is_on_floor():
		_jobs.erase(q.get_instance_id());_queen_gate_goal=Vector3.INF;_hold(q);return
	if ROUTE.near(q.global_position,p.global_position,ROUTE.QUEEN_GATE_RADIUS-.4,2.5):
		_jobs.erase(q.get_instance_id());_queen_gate_goal=Vector3.INF;_hold(q);return
	var goal:=ROUTE.queen_gate_approach(p.global_position)
	if _queen_gate_goal.is_finite() and goal.distance_to(_queen_gate_goal)<2.9 and _jobs.has(q.get_instance_id()):return
	var path:Array=[]
	if q.global_position.z<-59.6:path.append(ROUTE.QUEEN_GATE_JUNCTION)
	var side:=signf(q.global_position.x-goal.x)
	if absf(q.global_position.x-goal.x)>3.:
		goal.x=clampf(goal.x+side*2.8,-136.5,-104.)
		goal=ROUTE.queen_gate_approach(goal)
	path.append(goal)
	_queen_gate_goal=goal
	_add_job(q,path,0,false)

func _physics_process(dt: float) -> void:
	chapter.observe(main,game,dt)
	if not main.is_playing() or chapter.pending_native_source(main):return
	if not _offline() or not chapter.world_certified(main):
		# Runtime authority was lost. Preserve the saved pending stage,
		# but never leave collision/FarRest leases in a guest/uncertified world.
		# Release at the current physical position; a valid later title
		# load may explicitly restage, never a visible gameplay teleport.
		for entry in _saved.values():
			if is_instance_valid(entry.actor):_release_actor(entry.actor,true)
		if _queen_waiting_hidden and is_instance_valid(_queen()):_queen().show()
		_queen_waiting_hidden=false;_queen_handoff_staged=false
		_jobs.clear();_prepared=false;_stage_seen=""
		blocker="Opening cast authority unavailable; reload a validated host or local adventure."
		return
	var stage: String=chapter.stage()
	if stage!=_stage_seen:_apply_stage(stage)
	if main.in_cutscene:
		for entry in _saved.values():_hold(entry.actor)
		return
	var pl=main.player(1);var p: Node3D=pl.pet if pl!=null and not pl.remote and not pl.leaving and is_instance_valid(pl.pet) else null
	if p==null:return
	if stage==STATE.QUEEN and _queen_handoff_staged:
		if _queen_waiting_hidden:_hold(_queen())
		else:_approach_queen_gate(p)
	for job in _jobs.values():_step_job(job,p,dt)

func _exit_tree() -> void:
	for id in _saved.keys():
		var a=_saved[id].actor
		if is_instance_valid(a):_release_actor(a)

