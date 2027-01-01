extends Node
## Physical, host-authoritative Marty quest and first actual residue survey.
## Existing workbook/capture device are deliberately separate from Tarot.
const PORTAL_AUDIO=preload("res://scripts/ambient/portal_soundscape.gd")
const STATE=preload("res://scripts/story/marty_disturbance_state.gd")
const GUIDE=preload("res://scripts/rider_waite_guide_plan.gd")
const ACTOR_SCRIPT="res://scripts/rider_waite_guides_actor.gd"
const SEATS=preload("res://scripts/quest_carrier_seats.gd")
const SITE=preload("res://scripts/world/niu_hu_site_survey.gd")
const ART=preload("res://scripts/story/marty_disturbance_trace.gd")
const FENGXI_SITE=preload("res://scripts/story/fengxi_tabletop_mirror_review.gd")
const FENGXI_SOURCE=Vector2(128.,-368.)
const XIANHE_SITE=preload("res://scripts/story/xianhe_bridge_counterpart_review.gd")
const XIANHE_SOURCE=Vector2(-54.,-859.)
const APPROACH_DISTANCE:=13.
const LEAVE_DISTANCE:=19.
const TRACE_RANGE:=2.6
const TRACE_POINT:=SITE.PREPARED_POINT
const SOLID:=1|8
var main:Node
var mirror:Node
var fengxi:Node
var xianhe:Node
var _seen:Dictionary={}
var _trace_at:=Vector3.INF
var _trace:Node3D
var _site_retry:=0.
var _fengxi_warm_focus=false
var _xianhe_warm_focus=false
var _niu_focus_until:=0
# Only residue, not a model-envelope authorization. Its own measured
# geometry bounds fit well inside the surveyed original 2 m reserve.
const TRACE_BOUNDS:=AABB(Vector3(-.45,0.,-.45),Vector3(.90,.90,.90))
var _prompts:Dictionary={}
var _trace_survey_result:Dictionary={} # read-only native survey evidence

func setup(owner:Node)->Node:
	name="MartyDisturbanceRuntime"
	main=owner
	return self

func _ready()->void:
	mirror=load("res://scripts/story/niu_mirror_visit_runtime.gd").new().setup(main,self)
	add_child(mirror)

# The two dense private capture copies are never prepared simultaneously.
# An actual owner in either remains untouched. Idle copy priority can be
# transferred by a deliberate owned Inventory request near the other tear.
func reserve_fengxi_warm_focus(forced:bool)->bool:
	if is_instance_valid(xianhe) and (xianhe.review or not xianhe.active.is_empty() or xianhe.preparing):return false
	if _xianhe_warm_focus:
		if not forced or not is_instance_valid(xianhe) or not xianhe.release_idle_for_other():return false
	if _fengxi_warm_focus:return true
	if not FENGXI_SITE.CAMPAIGN_MOUNT_READY or not is_instance_valid(mirror) or not mirror.active.is_empty() or mirror.preparing:return false
	if not forced and (Time.get_ticks_msec()<_niu_focus_until or _trace_interested()):return false
	if not mirror.prepare_network():return false
	mirror.set_physics_process(false);_fengxi_warm_focus=true;return true
func release_fengxi_warm_focus()->void:
	_fengxi_warm_focus=false
	if is_instance_valid(mirror):mirror.set_physics_process(true)
func _ensure_nearby_fengxi_campaign()->void:
	if is_instance_valid(xianhe) and xianhe.review:return
	if not FENGXI_SITE.CAMPAIGN_MOUNT_READY or is_instance_valid(fengxi) or not _host_playing():return
	if is_instance_valid(main.get("world_stream_host")) or (is_instance_valid(main.get("net")) and main.net.mode!=0):return
	for pl in main.players:
		if pl.remote or pl.leaving or not is_instance_valid(pl.pet):continue
		var row=Game.marty_disturbance.row(pl.slot)
		if row.stage>STATE.STAGE_UNACCEPTED and row.has_talisman and not Game.marty_disturbance.has_stabilized_fengxi(pl.slot):
			var at:Vector3=pl.pet.global_position
			if Vector2(at.x,at.z).distance_to(FENGXI_SOURCE)<36.:
				fengxi=load("res://scripts/story/fengxi_mirror_visit_runtime.gd").new().setup(main,self);add_child(fengxi);return

func enable_native_fengxi_review()->bool:
	if is_instance_valid(xianhe) and (xianhe.review or not xianhe.active.is_empty() or xianhe.preparing):return false
	if _xianhe_warm_focus and not xianhe.release_idle_for_other():return false
	if not OS.is_debug_build() or not _host_playing() or not mirror.active.is_empty() or main.dungeon_has_visitors():return false
	if is_instance_valid(fengxi) and (fengxi.review or not fengxi.active.is_empty() or fengxi.preparing):return false
	if not mirror.prepare_network():return false
	if not is_instance_valid(fengxi):
		fengxi=load("res://scripts/story/fengxi_mirror_visit_runtime.gd").new().setup(main,self)
		add_child(fengxi)
	if not fengxi.enable_native_review():return false
	mirror.set_physics_process(false)
	return true

func enable_native_fengxi_battle_review()->bool:
	if not enable_native_fengxi_review():return false
	if fengxi.enable_native_battle_review():return true
	fengxi.stop_review();return false

# Explicit review teardown requires a safe native return first; never
# destroy an active legitimate alternate room or strand an occupied seat.
func stop_native_fengxi_review()->bool:
	if not is_instance_valid(fengxi):return true
	return fengxi.stop_review()

# Third independent native source. Only one dense private capture copy
# can own warm focus; deliberate owned use can retire another idle copy.
func reserve_xianhe_warm_focus(forced:bool)->bool:
	if _xianhe_warm_focus:return true
	if not XIANHE_SITE.CAMPAIGN_MOUNT_READY or not is_instance_valid(xianhe) or not is_instance_valid(mirror) or not mirror.active.is_empty() or mirror.preparing or main.dungeon_has_visitors():return false
	if is_instance_valid(fengxi) and (fengxi.review or not fengxi.active.is_empty() or fengxi.preparing):return false
	if not forced and (Time.get_ticks_msec()<_niu_focus_until or _trace_interested() or (is_instance_valid(fengxi) and fengxi.source_interested())):return false
	if is_instance_valid(fengxi) and not fengxi.prepare_network():return false
	if not mirror.prepare_network():return false
	mirror.set_physics_process(false)
	if is_instance_valid(fengxi):fengxi.set_physics_process(false)
	_xianhe_warm_focus=true;return true

func release_xianhe_warm_focus()->void:
	_xianhe_warm_focus=false
	if is_instance_valid(mirror):mirror.set_physics_process(true)
	if is_instance_valid(fengxi):fengxi.set_physics_process(true)

func _ensure_nearby_xianhe_campaign()->void:
	if not XIANHE_SITE.CAMPAIGN_MOUNT_READY or is_instance_valid(xianhe) or not _host_playing():return
	if is_instance_valid(main.get("world_stream_host")) or (is_instance_valid(main.get("net")) and main.net.mode!=0):return
	for pl in main.players:
		if pl.remote or pl.leaving or not is_instance_valid(pl.pet):continue
		var row=Game.marty_disturbance.row(pl.slot)
		if row.stage>STATE.STAGE_UNACCEPTED and row.has_talisman and not Game.marty_disturbance.has_stabilized_xianhe(pl.slot):
			var at:Vector3=pl.pet.global_position
			if Vector2(at.x,at.z).distance_to(XIANHE_SOURCE)<36.:
				xianhe=load("res://scripts/story/xianhe_mirror_visit_runtime.gd").new().setup(main,self);add_child(xianhe);return

func enable_native_xianhe_review()->bool:
	if not OS.is_debug_build() or not _host_playing() or not mirror.active.is_empty() or mirror.preparing or main.dungeon_has_visitors():return false
	if is_instance_valid(xianhe) and (xianhe.review or not xianhe.active.is_empty() or xianhe.preparing):return false
	if _xianhe_warm_focus and not xianhe.release_idle_for_other():return false
	if is_instance_valid(fengxi) and (fengxi.review or not fengxi.active.is_empty() or fengxi.preparing):return false
	if is_instance_valid(fengxi) and not fengxi.prepare_network():return false
	if not mirror.prepare_network():return false
	if not is_instance_valid(xianhe):
		xianhe=load("res://scripts/story/xianhe_mirror_visit_runtime.gd").new().setup(main,self);add_child(xianhe)
	if not xianhe.enable_native_review():return false
	mirror.set_physics_process(false)
	if is_instance_valid(fengxi):fengxi.set_physics_process(false)
	return true

func enable_native_xianhe_battle_review()->bool:
	if not enable_native_xianhe_review():return false
	if xianhe.enable_native_battle_review():return true
	xianhe.stop_review();return false

func stop_native_xianhe_review()->bool:
	if not is_instance_valid(xianhe):return true
	return xianhe.stop_review()

func resume_after_native_xianhe_review()->void:
	release_xianhe_warm_focus()

func _host_playing()->bool:
	return is_instance_valid(main) and is_inside_tree() and get_tree().root.get_node_or_null("Main")==main and main.is_playing() and not main.guest and main.get("in_cutscene")!=true

func _guide()->Node3D:
	if not Game.mansion_entry.intro_seen or not is_instance_valid(main.get("folk")) or not is_instance_valid(main.get("level")):return null
	var manor=main.level.get_node_or_null("ScaryMansion")
	if not is_instance_valid(manor):return null
	var spec:=GUIDE.spec_by_id(STATE.MARTY_ID)
	if spec.is_empty():return null
	var guide=main.folk.by_name.get(spec.name)
	if not is_instance_valid(guide) or not guide.is_inside_tree() or not guide.visible or guide.get_script()==null or guide.get_script().resource_path!=ACTOR_SCRIPT or guide.get_meta("stable_character_id","")!=STATE.MARTY_ID or guide.has_meta("guide_visual_invalid"):return null
	var anchor:Vector3=manor.to_global(spec.local)
	var delta:Vector3=guide.global_position-anchor
	if not delta.is_finite() or delta.slide(Vector3.UP).length()>.75 or absf(delta.y)>1.5:return null
	return guide

func _clear_ray(p:Pet,at:Vector3,exclude:Array[RID])->bool:
	if not at.is_finite() or p.get_world_3d()==null:return false
	var a:=p.global_position+Vector3.UP*.85
	var b:=at+Vector3.UP*.70
	if a.distance_squared_to(b)<.005:return true
	var q:=PhysicsRayQueryParameters3D.create(a,b,SOLID)
	q.exclude=exclude
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _near(p:Pet,at:Vector3,r:float,other:Node3D=null)->bool:
	if not at.is_finite():return false
	var d:=at-p.global_position
	if not d.is_finite() or absf(d.y)>1.5 or d.length()>r:return false
	var exclude:Array[RID]=[p.get_rid()]
	if other is CollisionObject3D:exclude.append(other.get_rid())
	return _clear_ray(p,at,exclude)

func _eligible(p:Pet)->bool:
	if not _host_playing() or not is_instance_valid(p) or not SEATS.eligible(main,p,true):return false
	var slot:int=SEATS.owner(main,p)
	return slot>0 and not p.frozen and not p.has_meta("dev_encounter_practice") and p.is_on_floor() and p.can_return_to_checkpoint() and not p.has_meta("opening_lan_hold") and not p.has_meta("two_spoons_custody") and not Pet._on_ride_surface(p) and (not p.rig or not p.rig.ragdolling) and not main.menu_for(slot) and not main.ferry_input_blocked(slot)

func _local_guest_row()->Dictionary:
	if not is_instance_valid(main.get("net")):return STATE.empty_row()
	var wire:Variant=main.net.get("guest_jui")
	if wire is Array and wire.size()>=3 and STATE.valid_wire(wire[2]):return wire[2]
	return STATE.empty_row()

func _trace_interested()->bool:
	if not STATE.TRACE_SITE_ACTIVE:return false
	if not is_instance_valid(main) or not main.is_playing() or main.get("in_cutscene")==true:return false
	for pl in main.players:
		if pl.leaving or not is_instance_valid(pl.pet):continue
		if not main.guest and is_instance_valid(mirror) and mirror.has_trace_lease(pl.slot,pl.pet):return true
		if not main.guest and not SEATS.eligible(main,pl.pet):continue
		var row:Dictionary=_local_guest_row() if main.guest else Game.marty_disturbance.row(pl.slot)
		if STATE.TRACE_ID in row.get("stabilized_ids",[]):continue
		if row.stage!=STATE.STAGE_ACCEPTED and not row.get("has_talisman",false):continue
		var p:Vector3=pl.pet.global_position
		if Vector2(p.x,p.z).distance_to(TRACE_POINT)<(LEAVE_DISTANCE if is_instance_valid(_trace) else APPROACH_DISTANCE):return true
	return false

## Terrain-support recheck only: the mounting survey has already certified
## actual empty geometry. Godot Pet bodies are also on SOLID layer 1, so
## exclude only real current Main Pet RIDs from this downward support ray.
## Otherwise a player standing over the visual could falsely retire it.
func _native_trace_support()->Dictionary:
	if not _trace_at.is_finite() or not is_instance_valid(main.get("level")):return {}
	var world:World3D=main.level.get_world_3d()
	if world==null:return {}
	var bodies:Array[RID]=[]
	for p in main.all_pets():
		if is_instance_valid(p) and p is Pet and p.is_inside_tree() and not p.is_queued_for_deletion() and p.get_world_3d()==world:bodies.append(p.get_rid())
	var a:=Vector3(TRACE_POINT.x,_trace_at.y+4.,TRACE_POINT.y)
	var b:=Vector3(TRACE_POINT.x,_trace_at.y-5.,TRACE_POINT.y)
	var ray:=PhysicsRayQueryParameters3D.create(a,b,1,bodies)
	return world.direct_space_state.intersect_ray(ray)

func _update_trace(dt:float)->void:
	# Do not force-load terrain, or survey/instantiate a distant creature.
	# Only near an accepted quest actor; disappearance on leaving does not
	# delete a seat's saved evidence.
	if not _trace_interested():
		_clear_trace()
		_site_retry=0.
		return
	if is_instance_valid(_trace):
		# Native terrain can stream out or change. A cold/wrong support cancels.
		var hit:=_native_trace_support()
		if not SITE._lower_floor(main.level,hit) or absf(Vector3(hit.position).y-_trace_at.y)>.08:
			_clear_trace()
			return
		_trace.animate(dt)
		return
	_site_retry=maxf(0.,_site_retry-dt)
	if _site_retry>0.:return
	_site_retry=1.0
	if not is_instance_valid(main.get("level")) or not is_instance_valid(main.get("exploration_map")):return
	if not SITE.valid_level(main.level,main.exploration_map):return
	var row:=SITE.inspect_pocket(main.level,main.exploration_map,TRACE_POINT,TRACE_BOUNDS)
	_trace_survey_result=row.duplicate(true)
	# The small surveyed shoulder can hold residue only, not a battle.
	if row.get("placement_ready",false)!=true or not row.get("at") is Vector3:return
	_trace_at=row.at
	_trace=ART.new().build()
	main.level.add_child(_trace)
	_trace.global_position=_trace_at
	if not main.guest:PORTAL_AUDIO.track(main,_trace,Vector3.UP*.43,true,_audio_surface)

func _audio_surface(slot:int,p:Node3D)->bool:
	if not is_instance_valid(_trace) or not _host_playing() or not is_instance_valid(mirror) or not mirror.campaign_available() or not mirror.active.is_empty():return false
	var pet:=p as Pet
	if not is_instance_valid(pet) or not SEATS.eligible(main,pet) or SEATS.owner(main,pet)!=slot:return false
	var row:Dictionary=Game.marty_disturbance.row(slot)
	return row.stage!=STATE.STAGE_UNACCEPTED and row.has_talisman and STATE.TRACE_ID not in row.stabilized_ids

func _clear_trace()->void:
	if is_instance_valid(_trace):_trace.queue_free()
	_trace=null;_trace_at=Vector3.INF

func _prompt(p:Pet,line:String)->void:
	if line.begins_with("Interact: "):
		preload("res://scripts/ui/context_interaction_offers.gd").publish(p,self,line.trim_prefix("Interact: ").capitalize())
	var now:=Time.get_ticks_msec()
	var id:=p.get_instance_id()
	if int(_prompts.get(id,0))>now:return
	_prompts[id]=now+4000
	_note(p,line)

func _note(p:Pet,line:String)->void:
	var slot:int=SEATS.owner(main,p) if not main.guest else 1
	if slot<=0:return
	var pl=main.player(slot)
	if pl==null:return
	# Do not leak another local seat's acceptance/progress via a global
	# banner; use its own view's existing per-seat notice.
	if pl.remote:
		if is_instance_valid(main.get("net")) and main.net.has_method("side_job_note"):main.net.side_job_note(slot,line)
	elif is_instance_valid(pl.map_notice) and not pl.leaving:
		main._show_local_notice(pl,line)

func _changed(slot:int)->void:
	Game.wallet_changed.emit(slot)

## Authenticated personal inventory action. No client-supplied target,
## owner, stage or reward. The initial small field tear is native survey
## mounted and nonblocking. Report stage is NOT a prerequisite.
func request_talisman_use(p:Pet,slot:int)->String:
	if not _host_playing() or not is_instance_valid(p) or not SEATS.eligible(main,p) or SEATS.owner(main,p)!=slot:return "unavailable"
	var row=Game.marty_disturbance.row(slot)
	if row.stage==STATE.STAGE_UNACCEPTED or not row.has_talisman:return "no_talisman"
	if is_instance_valid(xianhe) and xianhe.use_near(p):
		if not p.is_on_floor() or not p.can_return_to_checkpoint() or (p.rig and p.rig.ragdolling):return "busy"
		return xianhe.use(p,slot)
	if is_instance_valid(xianhe) and xianhe.review:return "not_near_tear"
	if XIANHE_SITE.CAMPAIGN_MOUNT_READY and Vector2(p.global_position.x,p.global_position.z).distance_to(XIANHE_SOURCE)<2.6:
		if Game.marty_disturbance.has_stabilized_xianhe(slot):return "locked"
		if is_instance_valid(main.get("world_stream_host")) or (is_instance_valid(main.get("net")) and main.net.mode!=0):return "talisman_dormant"
		_ensure_nearby_xianhe_campaign()
		if is_instance_valid(xianhe) and xianhe.campaign_available():return "talisman_dormant"
	if is_instance_valid(fengxi) and fengxi.use_near(p):
		if not p.is_on_floor() or not p.can_return_to_checkpoint() or (p.rig and p.rig.ragdolling):return "busy"
		return fengxi.use(p,slot)
	if is_instance_valid(fengxi) and fengxi.review:return "not_near_tear"
	# A host resident profile can mount a verified physical city tear;
	# unsupported networking/streaming near that known source fails
	# explicitly closed and never consumes/creates a personal entitlement.
	if FENGXI_SITE.CAMPAIGN_MOUNT_READY and not Game.marty_disturbance.has_stabilized_fengxi(slot) and Vector2(p.global_position.x,p.global_position.z).distance_to(FENGXI_SOURCE)<2.6 and (is_instance_valid(main.get("world_stream_host")) or (is_instance_valid(main.get("net")) and main.net.mode!=0)):return "talisman_dormant"
	if STATE.TRACE_ID in row.stabilized_ids:return "locked"
	if not p.is_on_floor() or not p.can_return_to_checkpoint() or (p.rig and p.rig.ragdolling):return "busy"
	# Actual owner inventory route only after the explicitly enabled
	# gated native battle. No host/client capture data or public activation.
	if is_instance_valid(mirror) and mirror.has_battle_owner(p):return mirror.request_battle_talisman(p,slot)
	if not is_instance_valid(_trace) or not _near(p,_trace_at,TRACE_RANGE) or not SITE._lower_floor(main.level,_native_trace_support()):return "not_near_tear"
	if (is_instance_valid(fengxi) and not fengxi.active.is_empty()) or (is_instance_valid(xianhe) and not xianhe.active.is_empty()):return "busy"
	if _xianhe_warm_focus:
		if not is_instance_valid(xianhe) or not xianhe.release_idle_for_other():return "talisman_dormant"
		_niu_focus_until=Time.get_ticks_msec()+15000
		mirror.warm_if_reported()
		return "talisman_dormant"
	if _fengxi_warm_focus:
		if not is_instance_valid(fengxi) or not fengxi.release_idle_for_niu():return "talisman_dormant"
		_niu_focus_until=Time.get_ticks_msec()+15000
		mirror.warm_if_reported()
		return "talisman_dormant"
	# Authentic possession and actual local tear have been proven. The
	# creature battle and realm replication are intentionally not active.
	if is_instance_valid(mirror) and mirror.visit_available() and mirror.activate_device(p,slot,_trace_at):return "ok"
	return "talisman_dormant"

func _physics_process(dt:float)->void:
	if not is_instance_valid(main) or not main.is_playing():
		_clear_trace();_seen.clear();return
	_update_trace(dt)
	if main.guest:
		# Presentation only: guest's accepted stage is host-projected.
		var pl=main.player(1)
		if pl!=null and is_instance_valid(pl.pet) and not pl.pet.menu_input_blocked and is_instance_valid(_trace) and _near(pl.pet,_trace_at,TRACE_RANGE):
			_prompt(pl.pet,"Use the Jade Chrono Talisman from Inventory." if _local_guest_row().get("has_talisman",false) else "Interact: inspect Niu Hu’s residue.")
		return
	if not _host_playing():_seen.clear();return
	_ensure_nearby_fengxi_campaign()
	_ensure_nearby_xianhe_campaign()
	var guide:=_guide()
	var live:Dictionary={}
	for pl in main.players:
		if pl.leaving or not is_instance_valid(pl.pet):continue
		var p:Pet=pl.pet
		var id:=p.get_instance_id()
		var stamp:float=p.last_interact_t
		live[id]=true
		var previous:float=float(_seen.get(id,stamp))
		_seen[id]=stamp # consume every edge, including those outside the quest
		var age:float=p.power_t-stamp
		var fresh:bool=is_finite(stamp) and stamp>previous and age>=0. and age<.20
		if is_instance_valid(xianhe) and xianhe.owns(p):
			if is_instance_valid(xianhe.battle_runtime) and is_instance_valid(xianhe.battle_runtime.actor):
				var crane=xianhe.battle_runtime.actor
				if crane.complete_review:_prompt(p,"Xianhe stabilized. Return through the dimensional tear." if crane.awarded else "Xianhe review seal complete. Return through the tear.")
				elif crane.yielded:_prompt(p,"Xianhe has yielded. Use your Jade Chrono Talisman nearby.")
			xianhe.exit_interact(p,fresh);continue
		if is_instance_valid(fengxi) and fengxi.owns(p):
			if is_instance_valid(fengxi.battle_runtime) and is_instance_valid(fengxi.battle_runtime.actor):
				var beast=fengxi.battle_runtime.actor
				if beast.complete_review:_prompt(p,"Fengxi stabilized. Return through the dimensional tear." if beast.snapshot().awarded else "Fengxi review seal complete. Return through the tear.")
				elif beast.yielded:_prompt(p,"Fengxi has yielded. Use your Jade Chrono Talisman nearby.")
			fengxi.exit_interact(p,fresh);continue
		if is_instance_valid(mirror) and mirror.owns(p):
			if mirror.has_battle_owner(p):
				if mirror.battle_actor.snapshot().awarded:_prompt(p,"Niu Hu stabilized. Return through the dimensional tear.")
				elif int(mirror.battle_actor.snapshot().sequence.phase)==mirror.battle_actor.SEQUENCE.Phase.YIELDED:_prompt(p,"Niu Hu has yielded. Use your Jade Chrono Talisman nearby.")
			mirror.exit_interact(p,fresh);continue
		if not _eligible(p):continue
		var stage:int=Game.marty_disturbance.row(pl.slot).stage
		if is_instance_valid(guide) and _near(p,guide.global_position,GUIDE.TALK_RANGE,guide):
			var repaired:Array=Game.marty_disturbance.row(pl.slot).stabilized_ids
			if not repaired.is_empty():
				if fresh:_note(p,"Marty: "+STATE.stabilized_summary(repaired))
				continue
			if fresh and stage!=STATE.STAGE_UNACCEPTED and Game.marty_disturbance.give_talisman_at_marty(pl.slot):
				_changed(pl.slot);_note(p,"Marty gave you the Jade Chrono Talisman.");continue
			match stage:
				STATE.STAGE_UNACCEPTED:
					if fresh and Game.marty_disturbance.accept(pl.slot):
						_changed(pl.slot);_note(p,"Marty gave you the Jade Chrono Talisman. Find a dimensional tear near old Lantern Town.")
					else:_prompt(p,"Interact: take Marty’s disturbance quest.")
				STATE.STAGE_TRACED:
					if fresh and Game.marty_disturbance.report_to_marty(pl.slot):
						_changed(pl.slot);_note(p,"Marty: Residue logged. Stabilization remains.")
					else:_prompt(p,"Interact: report Niu Hu’s residue.")
				STATE.STAGE_ACCEPTED:
					if fresh:_note(p,"Marty: Look around old Lantern Town for a tear." if STATE.TRACE_SITE_ACTIVE else "Marty: Reviewing the old Lantern Town approach.")
			continue
		if is_instance_valid(xianhe) and xianhe.visit_available() and not Game.marty_disturbance.has_stabilized_xianhe(pl.slot) and Game.marty_disturbance.row(pl.slot).has_talisman and is_instance_valid(xianhe.trace) and _near(p,xianhe.trace_at,TRACE_RANGE):
			_prompt(p,"Dimensional tear. Use your Jade Chrono Talisman from Inventory.");continue
		if is_instance_valid(fengxi) and not Game.marty_disturbance.has_stabilized_fengxi(pl.slot) and Game.marty_disturbance.row(pl.slot).has_talisman and is_instance_valid(fengxi.trace) and _near(p,fengxi.trace_at,TRACE_RANGE):
			_prompt(p,"Dimensional tear. Use your Jade Chrono Talisman from Inventory.");continue
		if Game.marty_disturbance.has_stabilized_niu(pl.slot):continue
		if stage>=STATE.STAGE_TRACED and Game.marty_disturbance.row(pl.slot).has_talisman and is_instance_valid(_trace) and _near(p,_trace_at,TRACE_RANGE):
			_prompt(p,"Dimensional tear. Use your Jade Chrono Talisman from Inventory.")
			continue
		if stage==STATE.STAGE_ACCEPTED and is_instance_valid(_trace) and _near(p,_trace_at,TRACE_RANGE):
			if fresh and Game.marty_disturbance.investigate_niu_trace(pl.slot):
				_changed(pl.slot);_note(p,"Residue recorded. Report to Marty.")
			else:_prompt(p,"Interact: inspect Niu Hu’s residue.")
	for id in _seen.keys():
		if not live.has(id):_seen.erase(id);_prompts.erase(id)
