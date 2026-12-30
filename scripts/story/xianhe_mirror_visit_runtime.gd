extends Node
## Native local resident campaign or explicit debug review. Separate
## private owner transition; no remote teleport, reward, new checkpoint or shared lease.
const SITE=preload("res://scripts/story/xianhe_bridge_counterpart_review.gd")
const STATE=preload("res://scripts/story/marty_disturbance_state.gd")
const SEATS=preload("res://scripts/quest_carrier_seats.gd")
const LAND=preload("res://scripts/high_lake_landform.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const REVIEW_ORIGIN=Vector3(3600.,150.,3600.)
## Exact original owner-confirmed north road shoulder, native source 17/17.
## Non-solid marker; actual caster stands on separate source native fit.
const TRACE=Vector2(-54.,-859.)
const TRACE_Y=172.1007
const PRIVATE_LAYERS=preload("res://scripts/props/lantern_air.gd")
const PORTAL_AUDIO=preload("res://scripts/ambient/portal_soundscape.gd")
const TEAR=preload("res://scripts/story/marty_disturbance_trace.gd")
const SHADER="""
shader_type canvas_item;
uniform float pressure:hint_range(0.0,1.0)=0.0;
void fragment(){
	vec2 p=(UV-.5)*vec2(1.7,1.);
	float r=length(p),a=atan(p.y,p.x);
	float twist=sin(a*8.+r*24.-TIME*6.)*.5+.5;
	float fracture=pow(abs(sin(a*12.+r*21.+TIME*4.)),16.);
	vec3 hue=mix(vec3(.15,.86,.55),vec3(.85,.17,.68),twist);
	float pull=smoothstep(.95-pressure*.96,.99-pressure*.78,r);
	float pulse=smoothstep(.78,1.,pressure);
	COLOR=vec4(mix(hue*.75+fracture*.28,vec3(.10,.035,.17),pulse*.90),max(pressure*pull*.85,pulse));
}
"""
var main:Node
var surface:Node
var room:Node3D
var review=false
var battle_runtime:Node
var prepared=false
var preparing=false
var active:Dictionary={}
var _overlay:ColorRect
var _exit_tear:Node3D
var _transition_age=0.
var _phase=""
var _resume_frozen=false
var _prewarm_attempted=false

func setup(owner:Node,source:Node)->Node:
	name="XianheMirrorVisitRuntime";main=owner;surface=source
	return self

## Only the native test calls this, not a command line/user setting.
func enable_native_review()->bool:
	if not OS.is_debug_build() or not _local_session() or not active.is_empty() or preparing:return false
	if not _retire_idle_copy(false):return false
	review=true;return true

func enable_native_battle_review()->bool:
	if not review or not visit_available() or not active.is_empty() or is_instance_valid(battle_runtime):return false
	return _ensure_battle_runtime()

func _ensure_battle_runtime()->bool:
	if is_instance_valid(battle_runtime):return true
	var source=load("res://scripts/story/xianhe_native_live_battle_review.gd") as Script
	if source==null:return false
	battle_runtime=source.new().setup(self);add_child(battle_runtime)
	return true

func campaign_available()->bool:return SITE.CAMPAIGN_MOUNT_READY and not review and _local_session()
func visit_available()->bool:return (review and OS.is_debug_build() and _local_session()) or campaign_available()
func _campaign_visit()->bool:return bool(active.get("campaign",false))

func _other_capture_active()->bool:
	return (is_instance_valid(surface.mirror) and not surface.mirror.active.is_empty()) or (is_instance_valid(surface.fengxi) and not surface.fengxi.active.is_empty())
func _other_realm_active()->bool:return _other_capture_active() or main.dungeon_has_visitors()

var trace:Node3D
var trace_at:=Vector3.INF
var survey:Dictionary={}
var retry:=0.

func _ground(h:Dictionary)->bool:
	return not h.is_empty() and is_instance_valid(main.level.high) and h.collider==main.level.high.get_node_or_null("Land/Ground")

func _trace_supported()->bool:
	if not trace_at.is_finite():return false
	var excluded:Array[RID]=[]
	for p in main.all_pets():
		if is_instance_valid(p) and p is Pet and p.is_inside_tree() and not p.is_queued_for_deletion() and p.get_world_3d()==main.level.get_world_3d():excluded.append(p.get_rid())
	var hit=main.level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(trace_at+Vector3.UP*.5,trace_at-Vector3.UP*.55,1,excluded))
	return _ground(hit) and hit.normal.y>=.81 and absf(hit.position.y-trace_at.y)<.08

func use_near(p:Pet)->bool:
	return owns(p) or (is_instance_valid(trace) and trace_at.is_finite() and p.global_position.distance_to(trace_at)<2.6)

func use(p:Pet,slot:int)->String:
	if Game.marty_disturbance.has_stabilized_xianhe(slot):return "locked"
	if owns(p):return battle_runtime.use(p,slot) if is_instance_valid(battle_runtime) else "talisman_dormant"
	if not active.is_empty():return "busy"
	if not visit_available() or not _reported(slot):return "unavailable"
	if _other_realm_active():return "busy"
	if not _trace_supported() or not surface._near(p,trace_at,2.6):return "not_near_tear"
	if campaign_available() and not prepared:
		if surface.reserve_xianhe_warm_focus(true):warm_if_reported(0.,true)
		return "talisman_dormant"
	return "ok" if activate_device(p,slot,trace_at) else "talisman_dormant"

func _local_session()->bool:
	return is_instance_valid(main) and main.is_inside_tree() and main.is_playing() and not main.guest and not main.in_cutscene and main.players.size()>=1 and not is_instance_valid(main.get("world_stream_host")) and (not is_instance_valid(main.get("net")) or main.net.mode==0)

func _reported(slot:int)->bool:
	return visit_available() and STATE.valid_slot(slot) and Game.marty_disturbance.row(slot).stage>STATE.STAGE_UNACCEPTED and Game.marty_disturbance.row(slot).has_talisman

func want_trace(slot:int)->bool:return _reported(slot)

func source_interested()->bool:
	if not visit_available():return false
	for pl in main.players:
		if pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not _reported(pl.slot) or Game.marty_disturbance.has_stabilized_xianhe(pl.slot):continue
		var p:Vector3=pl.pet.global_position
		if Vector2(p.x,p.z).distance_to(TRACE)<(42. if is_instance_valid(trace) else 36.):return true
	return false

func warm_if_reported(dt:float,forced:=false)->void:
	if not visit_available():return
	retry=maxf(0.,retry-dt)
	for pl in main.players:
		if pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not _reported(pl.slot) or Game.marty_disturbance.has_stabilized_xianhe(pl.slot):continue
		var p:Vector3=pl.pet.global_position
		if Vector2(p.x,p.z).distance_to(TRACE)>42.:continue
		if not is_instance_valid(trace) and retry<=0.:
			retry=1.
			# Native source and exact original owner bridge must still match.
			if not TRACE.is_finite():return
			var bridge=REG.resolve_owner(main.level,"bridge")
			if not is_instance_valid(bridge) or bridge.get_meta("stone_span_m",0.)!=40. or bridge.get_meta("open_water_arches",0)!=3:return
			var y:float=main.level.high.land_face_y(TRACE.x,TRACE.y)
			var h=main.level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(TRACE.x,y+4.,TRACE.y),Vector3(TRACE.x,y-5.,TRACE.y),1))
			if not _ground(h) or h.normal.y<.81 or absf(h.position.y-TRACE_Y)>.08:return
			trace_at=h.position
			trace=TEAR.new().build();trace.name="XianheBridgeReviewTear";main.add_child(trace);trace.global_position=trace_at;trace.global_basis=Basis(Quaternion(Vector3.UP,h.normal))
			if campaign_available():PORTAL_AUDIO.track(main,trace,Vector3.UP*.43,true,_audio_surface)
			retry=0.
		if is_instance_valid(trace) and not prepared and not preparing and not _prewarm_attempted and not _other_realm_active() and retry<=0.:
			if campaign_available() and not surface.reserve_xianhe_warm_focus(forced):return
			
			preparing=true;_prewarm_attempted=true;_prewarm.call_deferred()
		return

func _prewarm_failed()->void:
	prepared=false;preparing=false;_prewarm_attempted=false;retry=3.
	if not review:surface.release_xianhe_warm_focus()
	
func _prewarm()->void:
	if not visit_available():_prewarm_failed();return
	# Broad physical exclusion only for proposed detached volume, not a
	# repeated world census. No normal-world source is duplicated wholesale.
	var space=main.level.get_world_3d().direct_space_state
	var volume=BoxShape3D.new();volume.size=Vector3(450.,300.,450.)
	var query=PhysicsShapeQueryParameters3D.new();query.shape=volume;query.collision_mask=1|8;query.transform=Transform3D(Basis.IDENTITY,REVIEW_ORIGIN+Vector3.UP*5.)
	if not space.intersect_shape(query,1).is_empty():_prewarm_failed();return
	room=SITE.new();room.position=REVIEW_ORIGIN;room.visible=false;main.add_child(room)
	if not await room.build_live_review(main.level.high,self):
		room.queue_free();room=null;_prewarm_failed();return
	await get_tree().physics_frame
	await get_tree().physics_frame
	prepared=is_instance_valid(room) and visit_available()
	preparing=false
	if not prepared:
		if is_instance_valid(room):room.queue_free();room=null
		_prewarm_failed()

## Called by existing Main LAN preparation. Never enter unsupported
## replication while an actual private owner is visiting or native build
## is pending. An idle hidden copy can be disposed safely and rebuilt if
## returning to an offline resident local adventure later.
func _retire_idle_copy(keep_trace:bool)->bool:
	if not active.is_empty() or preparing:return false
	if is_instance_valid(battle_runtime):battle_runtime.clear();battle_runtime.queue_free();battle_runtime=null
	if is_instance_valid(room):
		room.get_parent().remove_child(room);room.queue_free()
	room=null;prepared=false;_prewarm_attempted=false
	if not keep_trace:
		if is_instance_valid(trace):trace.queue_free()
		trace=null;trace_at=Vector3.INF;retry=0.
	return true

func release_idle_for_other()->bool:
	if review or not _retire_idle_copy(true):return false
	surface.release_xianhe_warm_focus();return true

func prepare_network()->bool:
	if not _retire_idle_copy(false):return false
	var was_review=review
	review=false
	if was_review:surface.resume_after_native_xianhe_review()
	elif surface._xianhe_warm_focus:surface.release_xianhe_warm_focus()
	return true

func stop_review()->bool:
	if preparing:return false
	if not active.is_empty():
		var p=active.get("actor") as Pet
		if is_instance_valid(p):
			if not request_departure(p):return false
		else:_clear()
	return prepare_network()

func _audio_surface(slot:int,p:Node3D)->bool:
	if not campaign_available() or not active.is_empty() or not is_instance_valid(trace) or not _reported(slot) or Game.marty_disturbance.has_stabilized_xianhe(slot):return false
	var pet:=p as Pet
	return is_instance_valid(pet) and SEATS.eligible(main,pet) and SEATS.owner(main,pet)==slot and _trace_supported()

func owns(p:Pet)->bool:return not active.is_empty() and is_instance_valid(p) and active.get("actor")==p

## Keep only that already verified source tear resident while this exact
## live Main seat is visiting. Does NOT skip the original terrain support
## recheck, broaden any geometry exclusion, or force-load an invalid tear.
func has_trace_lease(slot:int,p:Pet)->bool:
	if not owns(p) or int(active.get("slot",0))!=slot:return false
	var pl=main.player(slot)
	return pl!=null and pl.pet==p and not pl.leaving

func _pose_fit(p:Pet,at:Vector3,mirror:bool)->Dictionary:
	if not at.is_finite():return {}
	var space=p.get_world_3d().direct_space_state
	var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.0,at-Vector3.UP*1.25,1,[p.get_rid()]))
	if hit.is_empty() or hit.normal.y<.76:return {}
	if mirror:
		if not is_instance_valid(room) or not room.is_native_deck(hit.collider):return {}
	elif not _ground(hit):return {}
	# Pet uses an authored upright BoxShape, not a capsule. Check the
	# actual rotated footprint corners/edges, then land above its highest
	# native support by the same 65mm safety gap as ordinary travel.
	if not p.col.shape is BoxShape3D:return {}
	var half:Vector3=p.col.shape.size*.5
	var hi:float=hit.position.y;var lo:float=hi
	for x:float in [-half.x,0.,half.x]:
		for z:float in [-half.z,0.,half.z]:
			var off:Vector3=p.col.global_basis*Vector3(x,0.,z)
			var foot:Vector3=hit.position+off.slide(Vector3.UP)
			var f=space.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.5,foot-Vector3.UP*.55,1,[p.get_rid()]))
			if f.is_empty() or f.normal.y<.76:return {}
			if mirror:
				if not room.is_native_deck(f.collider):return {}
			elif not _ground(f):return {}
			hi=maxf(hi,f.position.y);lo=minf(lo,f.position.y)
	if hi-lo>.34:return {}
	var target:Vector3=Vector3(hit.position.x,hi+.065,hit.position.z)
	var query=PhysicsShapeQueryParameters3D.new();query.shape=p.col.shape;query.collision_mask=1|8|(1<<22);query.exclude=[p.get_rid()]
	query.transform=p.col.global_transform;query.transform.origin+=target-p.global_position
	if not space.intersect_shape(query,1).is_empty():return {}
	return {"at":target,"floor":hit.position}

func exit_interact(p:Pet,fresh:bool)->void:
	if owns(p) and _phase=="" and fresh and is_instance_valid(room) and p.global_position.distance_to(active.mirror_origin)<2.6 and p.is_on_floor() and p.can_return_to_checkpoint():_begin("exit",p)

## Called only from the exact host-owned inventory request in runtime.
## No B edge, no fake entitlement and no requirement to report the trace.
func activate_device(p:Pet,slot:int,trace_at:Vector3)->bool:
	if not _reported(slot) or Game.marty_disturbance.has_stabilized_xianhe(slot) or _other_realm_active() or not prepared or not active.is_empty() or not is_instance_valid(room) or not SEATS.eligible(main,p) or SEATS.owner(main,p)!=slot or not p.can_return_to_checkpoint() or not p.is_on_floor():return false
	if not trace_at.is_finite() or p.global_position.distance_to(trace_at)>2.6:return false
	# Native actual source position and counterpart x/z. Avoid arbitrary
	# guessed spawn placement; decline if the exact correspondence fails fit.
	var a=p.global_position
	var source=_pose_fit(p,a,false)
	# The original tear is beside a bridge landing. The private flight
	# corridor cannot include that ordinary road; rebase only to a native
	# source bridge pad, fit the exact current hero body and preserve heading.
	var source_relative=room.to_global(a-SITE.SOURCE_ORIGIN)
	var dest={}
	var candidates=room.entry_pads.duplicate()
	candidates.sort_custom(func(m,n):return m.global_position.distance_squared_to(source_relative)<n.global_position.distance_squared_to(source_relative))
	for marker in candidates:
		dest=_pose_fit(p,marker.global_position,true)
		if not dest.is_empty():break
	if source.is_empty() or dest.is_empty():return false
	var pl=main.player(slot)
	if pl==null or pl.remote or not is_instance_valid(pl.cam) or not is_instance_valid(pl.cam.cam) or not is_instance_valid(pl.view):return false
	var cam=pl.cam.cam
	var mask:int=PRIVATE_LAYERS.private_layer(p.prefix)
	if (cam.cull_mask&mask)==0:return false
	# All actual passive local views already use private cabin/air layers.
	# Verify their current masks instead of changing them or scanning world.
	for passive in main.players:
		if passive==pl or passive.leaving or passive.remote:continue
		if not is_instance_valid(passive.cam) or not is_instance_valid(passive.cam.cam) or (passive.cam.cam.cull_mask&mask)!=0:return false
	var campaign=campaign_available()
	if campaign and not _ensure_battle_runtime():return false
	if not room.set_review_render_lease(mask):return false
	active={"actor":p,"slot":slot,"campaign":campaign,"source":source.at,"mirror_origin":dest.at,"checkpoint":Game.checkpoint_for(slot),"environment":cam.environment,"far":cam.far}
	p.set_meta("xianhe_mirror_review",true)
	_exit_tear=TEAR.new().build();_exit_tear.name="MirrorReturnTear";_exit_tear.position=room.to_local(dest.at)-Vector3.UP*.065
	room.add_child(_exit_tear);room.apply_review_layer(_exit_tear)
	if _campaign_visit():PORTAL_AUDIO.track(main,_exit_tear,Vector3.UP*.43,false,_audio_return)
	_begin("enter",p);return true

func _audio_return(slot:int,p:Node3D)->bool:
	return _campaign_visit() and slot==int(active.get("slot",0)) and owns(p as Pet) and _phase==""

func _begin(direction:String,p:Pet)->void:
	if _phase!="" or not owns(p):return
	_phase=direction;_transition_age=0.;_resume_frozen=p.frozen;p.frozen=true;p.velocity=Vector3.ZERO
	var pl=main.player(active.slot)
	if pl==null or not is_instance_valid(pl.view):return
	_overlay=ColorRect.new();_overlay.name="XianheSeatMirrorPullThrough";_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader=Shader.new();shader.code=SHADER
	var material=ShaderMaterial.new();material.shader=shader
	_overlay.material=material;pl.view.add_child(_overlay);_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _move(p:Pet,to:Vector3)->void:
	var pl=main.player(active.slot)
	var yaw:float=pl.cam.yaw;var pitch:float=pl.cam.pitch
	p.velocity=Vector3.ZERO;p.global_position=to;p.reset_physics_interpolation()
	pl.cam.snap();pl.cam.yaw=yaw;pl.cam.pitch=pitch
	pl.cam._apply();pl.cam._place_eye(0.)

func _camera_enter()->void:
	var pl=main.player(active.slot)
	var cam=pl.cam.cam
	var env:Environment=room.review_environment
	cam.environment=env;cam.far=420.
	active.actor.set_meta("xianhe_mirror_review_environment",env)
	active["owned_environment"]=env

func _camera_restore()->void:
	if active.is_empty():return
	var p=active.get("actor")
	if is_instance_valid(p):p.remove_meta("xianhe_mirror_review_environment")
	var pl=main.player(active.slot)
	if pl!=null and is_instance_valid(pl.cam) and is_instance_valid(pl.cam.cam):
		var cam=pl.cam.cam
		if cam.environment==active.get("owned_environment"):cam.environment=active.environment
		if cam.far==420.:cam.far=active.far

func _clear()->void:
	if is_instance_valid(battle_runtime):battle_runtime.clear()
	_camera_restore()
	var p=active.get("actor")
	if is_instance_valid(p):
		p.remove_meta("xianhe_mirror_review")
		if _phase!="":p.frozen=_resume_frozen
	if is_instance_valid(_overlay):_overlay.queue_free()
	if is_instance_valid(_exit_tear):
		_exit_tear.queue_free()
	_exit_tear=null
	if is_instance_valid(room):room.release_review_render_lease()
	_overlay=null;_phase="";active.clear()

func _kettle(p:Pet)->void:
	# Native Pet's own respawn handles actual checkpoint. Do not rewrite it,
	# pick another seat's location, or cut its death ragdoll short.
	if p.death_active:return
	p.frozen=false;p.respawn()
	# Never discard the lease while actor is still detached. The normal
	# native respawn must actually relocate the exact seat.
	if p.global_position.distance_to(REVIEW_ORIGIN)>260.:_clear()
	else:
		if is_instance_valid(_overlay):_overlay.queue_free()
		_overlay=null;_phase=""

## Used only by Main's existing local leave path; no different actor
## may inherit a detached realm position during departure or character switch.
func request_departure(p:Pet)->bool:
	if not owns(p):return true
	if p.death_active:return false
	var d=_pose_fit(p,active.source,false)
	if d.is_empty():_kettle(p)
	else:_move(p,d.at);_clear()
	return not owns(p)

func _physics_process(dt:float)->void:
	if active.is_empty():
		if not _local_session() and not preparing:prepare_network()
		elif campaign_available() and not source_interested() and not preparing:
			if prepared or is_instance_valid(trace) or surface._xianhe_warm_focus:
				if _retire_idle_copy(false):surface.release_xianhe_warm_focus()
		elif visit_available():
			warm_if_reported(dt)
			if is_instance_valid(trace):trace.animate(dt)
		return
	if is_instance_valid(_exit_tear):_exit_tear.animate(dt)
	var p=active.get("actor") as Pet
	if not is_instance_valid(p):_clear();return
	var pl=main.player(active.slot)
	if pl==null or pl.pet!=p or pl.leaving or not _local_session() or not _reported(active.slot) or _other_capture_active():
		# If old actor is still the real occupied seat, safely return it first.
		if pl!=null and pl.pet==p and not p.death_active:_kettle(p)
		else:_clear()
		return
	if p.death_active:
		# Ordinary lethal recovery must finish its own sequence and camera
		# lease is released once actor actually leaves the detached realm.
		if p.global_position.distance_to(REVIEW_ORIGIN)>260.:_clear()
		return
	if _phase=="":
		if p.global_position.distance_to(REVIEW_ORIGIN)>260.:
			_clear()
		elif is_instance_valid(battle_runtime):battle_runtime.tick(p,dt)
		return
	var before=_transition_age;_transition_age+=dt
	var front=clampf(_transition_age/.22,0.,1.);var back=1.-clampf((_transition_age-.22)/.35,0.,1.)
	if is_instance_valid(_overlay):_overlay.material.set_shader_parameter("pressure",minf(front,back))
	if before<.22 and _transition_age>=.22:
		if _phase=="enter":
			var d=_pose_fit(p,active.mirror_origin,true)
			if d.is_empty():_clear();return
			_camera_enter();_move(p,d.at)
		else:
			var d=_pose_fit(p,active.source,false)
			if d.is_empty():_kettle(p);return
			_move(p,d.at);_camera_restore()
	if _transition_age>=.57:
		p.frozen=_resume_frozen
		if is_instance_valid(_overlay):_overlay.queue_free()
		_overlay=null
		if _phase=="exit":
			if _campaign_visit():PORTAL_AUDIO.crossing(main,p)
			_clear()
		else:
			_phase=""
			if is_instance_valid(battle_runtime) and not battle_runtime.mount(p):_kettle(p)
			elif _campaign_visit() and is_instance_valid(battle_runtime):PORTAL_AUDIO.crossing(main,p)
