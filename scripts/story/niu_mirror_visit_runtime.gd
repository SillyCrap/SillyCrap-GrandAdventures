extends Node
## Gated local Main transition review. No public campaign entry, remote
## teleport, capture, reward, saved checkpoint mutation or shared lease.
const BATTLE_SOURCE="res://scripts/story/niu_native_battle_review.gd"
const SITE=preload("res://scripts/story/niu_mirror_lantern_site.gd")
const STATE=preload("res://scripts/story/marty_disturbance_state.gd")
const SEATS=preload("res://scripts/quest_carrier_seats.gd")
const SURVEY=preload("res://scripts/world/niu_hu_site_survey.gd")
const REVIEW_ORIGIN=Vector3(1800.,50.,1800.)
const TRACE=Vector2(-26.,-12.)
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
var battle_review=false
var engaging_review=false
var battle_actor:Node3D
var battle_lease:RefCounted
var _battle_next=0.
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
	name="NiuhuMirrorVisitRuntime";main=owner;surface=source
	return self

## Only the native test calls this, not a command line/user setting.
func enable_native_review()->bool:
	if not OS.is_debug_build() or not _local_session() or not active.is_empty():return false
	review=true;return true

## A separate explicit debug native battle test entry. Existing travel
## review tests and public asset/dormant campaign routing stay unchanged.
func enable_native_battle_review()->bool:
	if not enable_native_review():return false
	battle_review=true;return true

func enable_engaging_battle_review()->bool:
	if not enable_native_battle_review():return false
	engaging_review=true;return true

## Public admission is deliberately limited to the currently proven
## offline resident local profile. Unsupported profiles keep the device;
## there is no fallback remote relocation, fake reward or consumed item.
func campaign_available()->bool:
	return SITE.CAMPAIGN_MOUNT_READY and not review and _local_session()
func visit_available()->bool:return (review and _local_session()) or campaign_available()
func _campaign_visit()->bool:return bool(active.get("campaign",false))
func _battle_enabled()->bool:return _campaign_visit() or (review and battle_review)
func _stronger_battle()->bool:return _campaign_visit() or engaging_review
func authorizes_campaign_actor(body:Node,p:Node,slot:int,token:RefCounted)->bool:
	if not campaign_available() or not _campaign_visit() or not is_instance_valid(body) or body!=battle_actor or not is_instance_valid(room) or body.get_parent()!=room or token==null or token!=battle_lease or _phase!="" or not owns(p) or slot!=active.get("slot",0):return false
	var pl=main.player(slot)
	return pl!=null and pl.pet==p and not pl.remote and not pl.leaving and Game.wallet_owner(p)==slot and Game.marty_disturbance.row(slot).has_talisman

func _battle_authority(p:Node,token:RefCounted)->bool:
	if not _battle_enabled() or not visit_available() or _phase!="" or not owns(p) or token!=battle_lease or not is_instance_valid(room):return false
	if _campaign_visit() and not authorizes_campaign_actor(battle_actor,p,active.slot,token):return false
	var pl=main.player(active.slot)
	return pl!=null and pl.pet==p and not pl.remote and not pl.leaving and p.global_position.distance_to(REVIEW_ORIGIN)<100.

func _mount_battle(p:Pet)->bool:
	if not _battle_enabled():return true
	if not owns(p) or _phase!="" or is_instance_valid(battle_actor):return false
	var actor_script=load(BATTLE_SOURCE) as Script
	if actor_script==null:return false
	battle_lease=RefCounted.new()
	battle_actor=actor_script.new();battle_actor.name="NativeNiuhuBattleReview"
	room.add_child(battle_actor)
	battle_actor.global_position=room.arena_center.global_position+Vector3.UP*.05
	# Explicit per-test balance, not a final campaign design. Actor native
	# true source support and conservative envelope must be clear.
	var stronger=_stronger_battle();var campaign=_campaign_visit()
	var goal:int=6 if stronger else 2
	var radius:float=2.35 if stronger else 1.8
	var push:float=2.5 if stronger else 2.2
	var setup_ok:bool=battle_actor.setup_campaign(main,p,active.slot,battle_lease,_battle_authority,room.native_ground,goal,radius,push) if campaign else battle_actor.setup_review(main,p,active.slot,battle_lease,_battle_authority,room.native_ground,goal,radius,push)
	if not setup_ok or not battle_actor.set_review_render_mask(room.review_render_mask) or (stronger and not (battle_actor.enable_campaign_phase() if campaign else battle_actor.enable_engaging_review())):
		battle_actor.queue_free();battle_actor=null;battle_lease=null;return false
	_battle_next=.55;return true

func has_battle_owner(p:Pet)->bool:
	return _battle_enabled() and owns(p) and is_instance_valid(battle_actor) and _battle_authority(p,battle_lease)

func request_battle_talisman(p:Pet,slot:int)->String:
	if not has_battle_owner(p) or active.slot!=slot:return "unavailable"
	if int(battle_actor.snapshot().sequence.phase)!=battle_actor.SEQUENCE.Phase.YIELDED:return "busy"
	return "ok" if battle_actor.use_talisman_review(p) else "too_far"

func _battle_tick(p:Pet,dt:float)->void:
	if not has_battle_owner(p) or not battle_actor.active:return
	_battle_next=maxf(0.,_battle_next-dt)
	if _battle_next>0. or p.menu_input_blocked or not battle_actor.motion.is_empty() or int(battle_actor.snapshot().sequence.phase)!=battle_actor.SEQUENCE.Phase.READY:return
	# Local review-only automatic attack on actual close, live owner.
	# No movement/charge/targeting claims: source fast locomotion is a
	# distinct open gate. Explicit actor-local LOS before starting.
	var gap:float=p.global_position.distance_to(battle_actor.global_position)
	if _stronger_battle() and battle_actor.phase_step!=null:
		if battle_actor.phase_step.busy():return
		if gap>3.85:
			if battle_actor.begin_phase_step_review():_battle_next=.65
			return
	if gap>(3.65 if _stronger_battle() else 3.15) or not battle_actor._line_clear(battle_actor.global_position+Vector3.UP*.65,p.global_position+Vector3.UP*.65):return
	if battle_actor.begin_attack_review():
		_battle_next=2.25 if _stronger_battle() and battle_actor.snapshot().sequence.remaining_review_contacts<=3 else 2.65

func _clear_battle()->void:
	if is_instance_valid(battle_actor):
		battle_actor.abort_review();battle_actor.queue_free()
	battle_actor=null;battle_lease=null;_battle_next=0.
	if is_instance_valid(room) and _battle_enabled():
		if _campaign_visit():room.restore_campaign_breakaways(self)
		else:room.review_restore_breakaways()

func _local_session()->bool:
	return is_instance_valid(main) and main.is_inside_tree() and main.is_playing() and not main.guest and not main.in_cutscene and main.players.size()>=1 and not is_instance_valid(main.get("world_stream_host")) and (not is_instance_valid(main.get("net")) or main.net.mode==0)

func _reported(slot:int)->bool:
	return visit_available() and STATE.valid_slot(slot) and Game.marty_disturbance.row(slot).stage>STATE.STAGE_UNACCEPTED and Game.marty_disturbance.row(slot).has_talisman

func want_trace(slot:int)->bool:return _reported(slot)

func warm_if_reported()->void:
	if not visit_available() or preparing or prepared or _prewarm_attempted:return
	for pl in main.players:
		if not pl.remote and not pl.leaving and _reported(pl.slot) and not Game.marty_disturbance.has_stabilized_niu(pl.slot):
			_prewarm_attempted=true;preparing=true;_prewarm.call_deferred();return

func _prewarm()->void:
	if not visit_available():preparing=false;return
	# Broad physical exclusion only for proposed detached volume, not a
	# repeated world census. No normal-world source is duplicated wholesale.
	var space=main.level.get_world_3d().direct_space_state
	var volume=BoxShape3D.new();volume.size=Vector3(76.,82.,62.)
	var query=PhysicsShapeQueryParameters3D.new();query.shape=volume;query.collision_mask=1|8;query.transform=Transform3D(Basis.IDENTITY,REVIEW_ORIGIN+Vector3.UP*5.)
	if not space.intersect_shape(query,1).is_empty():preparing=false;return
	room=SITE.new();room.position=REVIEW_ORIGIN;room.visible=false;main.add_child(room)
	if not await room.build_incremental():
		room.queue_free();room=null;preparing=false;return
	await get_tree().physics_frame
	await get_tree().physics_frame
	prepared=is_instance_valid(room) and visit_available()
	preparing=false
	if not prepared and is_instance_valid(room):room.queue_free();room=null

## Called by existing Main LAN preparation. Never enter unsupported
## replication while an actual private owner is visiting or native build
## is pending. An idle hidden copy can be disposed safely and rebuilt if
## returning to an offline resident local adventure later.
func prepare_network()->bool:
	if not active.is_empty() or preparing:return false
	if is_instance_valid(room):
		room.get_parent().remove_child(room);room.queue_free()
	room=null;prepared=false;_prewarm_attempted=false
	return true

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
		if not is_instance_valid(room) or hit.collider!=room.native_ground:return {}
	elif not SURVEY._lower_floor(main.level,hit):return {}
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
				if f.collider!=room.native_ground:return {}
			elif not SURVEY._lower_floor(main.level,f):return {}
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
	if not _reported(slot) or Game.marty_disturbance.has_stabilized_niu(slot) or not prepared or not active.is_empty() or not is_instance_valid(room) or not SEATS.eligible(main,p) or SEATS.owner(main,p)!=slot or not p.can_return_to_checkpoint() or not p.is_on_floor():return false
	if is_instance_valid(surface.fengxi) and not surface.fengxi.active.is_empty():return false
	if not trace_at.is_finite() or p.global_position.distance_to(trace_at)>2.6:return false
	# Native actual source position and counterpart x/z. Avoid arbitrary
	# guessed spawn placement; decline if the exact correspondence fails fit.
	var a=p.global_position
	var source=_pose_fit(p,a,false)
	var mirror_xz=Vector2(a.x,a.z)
	var inside=room.to_global(Vector3(mirror_xz.x,room.ground_y(mirror_xz.x,mirror_xz.y),mirror_xz.y))
	var dest=_pose_fit(p,inside,true)
	if dest.is_empty():
		for radius:float in [.35,.7,1.05]:
			for i in 8:
				var next=mirror_xz+Vector2.from_angle(TAU*float(i)/8.)*radius
				var target=room.to_global(Vector3(next.x,room.ground_y(next.x,next.y),next.y))
				dest=_pose_fit(p,target,true)
				if not dest.is_empty():break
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
	if not room.set_review_render_lease(mask):return false
	active={"actor":p,"slot":slot,"campaign":campaign_available(),"source":source.at,"mirror_origin":dest.at,"checkpoint":Game.checkpoint_for(slot),"environment":cam.environment,"far":cam.far}
	p.set_meta("niu_mirror_review",true)
	_exit_tear=TEAR.new().build();_exit_tear.name="MirrorReturnTear";_exit_tear.position=room.to_local(dest.at)-Vector3.UP*.065
	room.add_child(_exit_tear);room._fx.append(_exit_tear);room._apply_review_layer(_exit_tear)
	if _campaign_visit():PORTAL_AUDIO.track(main,_exit_tear,Vector3.UP*.43,false,_audio_return)
	_begin("enter",p);return true

func _audio_return(slot:int,p:Node3D)->bool:
	return _campaign_visit() and slot==int(active.get("slot",0)) and owns(p as Pet) and _phase==""

func _begin(direction:String,p:Pet)->void:
	if _phase!="" or not owns(p):return
	_phase=direction;_transition_age=0.;_resume_frozen=p.frozen;p.frozen=true;p.velocity=Vector3.ZERO
	var pl=main.player(active.slot)
	if pl==null or not is_instance_valid(pl.view):return
	_overlay=ColorRect.new();_overlay.name="NiuhuSeatMirrorPullThrough";_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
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
	var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#150e27")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#60527f");env.ambient_light_energy=.38
	cam.environment=env;cam.far=95.
	active.actor.set_meta("niu_mirror_review_environment",env)
	active["owned_environment"]=env

func _camera_restore()->void:
	if active.is_empty():return
	var p=active.get("actor")
	if is_instance_valid(p):p.remove_meta("niu_mirror_review_environment")
	var pl=main.player(active.slot)
	if pl!=null and is_instance_valid(pl.cam) and is_instance_valid(pl.cam.cam):
		var cam=pl.cam.cam
		if cam.environment==active.get("owned_environment"):cam.environment=active.environment
		if cam.far==95.:cam.far=active.far

func _clear()->void:
	_clear_battle()
	_camera_restore()
	var p=active.get("actor")
	if is_instance_valid(p):
		p.remove_meta("niu_mirror_review")
		if _phase!="":p.frozen=_resume_frozen
	if is_instance_valid(_overlay):_overlay.queue_free()
	if is_instance_valid(_exit_tear):
		if is_instance_valid(room):room._fx.erase(_exit_tear)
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
	if p.global_position.distance_to(REVIEW_ORIGIN)>100.:_clear()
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
	if active.is_empty():warm_if_reported();return
	var p=active.get("actor") as Pet
	if not is_instance_valid(p):_clear();return
	var pl=main.player(active.slot)
	if pl==null or pl.pet!=p or pl.leaving or not _local_session() or not _reported(active.slot):
		# If old actor is still the real occupied seat, safely return it first.
		if pl!=null and pl.pet==p and not p.death_active:_kettle(p)
		else:_clear()
		return
	if p.death_active:
		# Ordinary lethal recovery must finish its own sequence and camera
		# lease is released once actor actually leaves the detached realm.
		if p.global_position.distance_to(REVIEW_ORIGIN)>100.:_clear()
		return
	if _phase=="":
		if p.global_position.distance_to(REVIEW_ORIGIN)>100.:
			_clear()
		else:_battle_tick(p,dt)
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
			if _battle_enabled() and not _mount_battle(p):_kettle(p)
			elif _campaign_visit():PORTAL_AUDIO.crossing(main,p)
