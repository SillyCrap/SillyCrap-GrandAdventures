extends Node
## Actual private resident-local encounter and explicit native review.
## Campaign requires independent exact actor/source/owner lease; no economic reward.
const ACTOR="res://scripts/story/fengxi_native_tusk_contact_review.gd"
const VISIT="res://scripts/story/fengxi_mirror_visit_runtime.gd"
const TEAR=preload("res://scripts/story/marty_disturbance_trace.gd")
var visit:Node
var main:Node
var actor:Node3D
var lease:RefCounted
var next_attack:=0.
var phase_cooldown:=0.
var phase_age:=0.
var phase_target:=Vector3.INF
var phase_yaw:=0.
var phase_marker:Node3D
var phase_kind:=""
var actual_phases:=0
var phase_repositions:=0
var phase_turns:=0
var phase_cancels:=0
var phase_origin:=Vector3.INF
var last_phase_at:=Vector3.INF

func setup(owner:Node)->Node:
 name="FengxiExplicitNativeLiveBattleReview"
 visit=owner;main=owner.main
 return self
func authorizes_native_actor(body:Node,p:Node,slot:int,token:RefCounted)->bool:
 if not is_instance_valid(visit) or visit.get_script()==null or visit.get_script().resource_path!=VISIT or visit.battle_runtime!=self or not visit.visit_available() or visit._phase!="" or not visit.owns(p) or not is_instance_valid(actor) or body!=actor or token==null or token!=lease or not is_instance_valid(visit.room) or actor.get_parent()!=visit.room or slot!=int(visit.active.get("slot",0)):return false
 if visit._campaign_visit():
  if not visit.campaign_available() or not visit.room.CAMPAIGN_MOUNT_READY:return false
 elif not OS.is_debug_build() or not visit.review:return false
 if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or get_tree().root.get_node_or_null("Main")!=main or not p.has_meta("fengxi_mirror_review") or p.global_position.distance_to(visit.REVIEW_ORIGIN)>260.:return false
 var pl=main.player(slot)
 return pl!=null and pl.pet==p and not pl.remote and not pl.leaving and Game.wallet_owner(p)==slot and Game.marty_disturbance.row(slot).has_talisman
func verify_native_owner(p:Node,token:RefCounted)->bool:
 return authorizes_native_actor(actor,p,int(visit.active.get("slot",0)),token)
func mount(p:Pet)->bool:
 if not visit.owns(p) or visit._phase!="" or is_instance_valid(actor):return false
 var source=load(ACTOR) as Script
 if source==null:return false
 lease=RefCounted.new()
 actor=source.new();actor.name="ActualNativeFengxiLiveBattleReview";visit.room.add_child(actor)
 actor.global_position=visit.room.native_arena.global_position
 var ok=actor.setup_campaign(self,visit.room,p,int(visit.active.slot),lease) if visit._campaign_visit() else actor.setup_live_review(self,visit.room,p,int(visit.active.slot),lease)
 if not ok:
  clear();return false
 visit.room.apply_review_layer(actor)
 next_attack=.7;phase_cooldown=.5
 actual_phases=0;phase_repositions=0;phase_turns=0;phase_cancels=0;last_phase_at=Vector3.INF
 return true
func use(p:Pet,slot:int)->String:
 if not authorizes_native_actor(actor,p,slot,lease) or not actor.active:return "unavailable"
 if not actor.yielded or actor.complete_review or actor.motion!="":return "busy"
 return "ok" if actor.use_talisman_review(p,lease,Game,true) else "too_far"
func phase_busy()->bool:return phase_target.is_finite()
func clear_phase(cancel:=false)->void:
 if cancel and phase_busy():phase_cancels+=1
 phase_target=Vector3.INF;phase_age=0.;phase_kind=""
 if is_instance_valid(phase_marker):phase_marker.queue_free()
 phase_marker=null
func clear()->void:
 clear_phase()
 if is_instance_valid(actor):actor.abort_review();actor.queue_free()
 actor=null;lease=null;next_attack=0.;phase_cooldown=0.
func _begin_native_phase(p:Pet,turn_only:bool)->bool:
 if phase_busy() or phase_cooldown>0. or not verify_native_owner(p,lease) or not actor.active or actor.motion!="" or actor.yielded or actor.complete_review or p.menu_input_blocked:return false
 var at:Vector3=actor.global_position
 var choice:Dictionary={}
 var kind="turn" if turn_only else "side_step"
 if turn_only:
  choice=actor.native_phase_fit(at)
 else:
  # Choose a real bounded lateral destination, not an arbitrary teleport.
  # The source-certified lower-market reserve is rechecked in its actual
  # current copied city before and at commit. Clear of current hero box.
  var candidates:Array=[]
  var toward=(at-p.global_position).slide(Vector3.UP).normalized()
  if toward.length_squared()<.0001:return false
  for radius:float in [2.15,2.45,2.8]:
   for angle:float in [PI*.5,-PI*.5,PI*.36,-PI*.36,PI*.22,-PI*.22,0.]:
    var direction=toward.rotated(Vector3.UP,angle)
    var dest=p.global_position+direction*radius
    var fit=actor.native_phase_fit(dest)
    if fit.is_empty() or fit.at.distance_to(at)<1.6:continue
    candidates.append([absf(direction.dot(toward)),fit.at.distance_to(at),fit])
  candidates.sort_custom(func(a,b):return a[0]<b[0] or (is_equal_approx(a[0],b[0]) and a[1]<b[1]))
  if not candidates.is_empty():choice=candidates[0][2]
 if choice.is_empty():return false
 var yaw=actor.native_heading_for(p.global_position,choice.at)
 if not is_finite(yaw):return false
 phase_target=choice.at;phase_yaw=yaw;phase_origin=at;phase_age=0.;phase_kind=kind
 phase_marker=TEAR.new().build();phase_marker.name="FengxiTelegraphedNativeDimensionalPivot";visit.room.add_child(phase_marker);phase_marker.global_position=phase_target;phase_marker.scale=Vector3.ONE*1.6
 visit.room.apply_review_layer(phase_marker)
 actor._sound("whoosh",phase_origin)
 return true
func _tick_phase(p:Pet,dt:float)->void:
 if not phase_busy():return
 if p.menu_input_blocked or not verify_native_owner(p,lease) or not actor.active or actor.motion!="" or actor.yielded or actor.complete_review:
  clear_phase(true);phase_cooldown=.9;return
 phase_age+=dt
 if is_instance_valid(phase_marker):phase_marker.scale=Vector3.ONE*(1.6+.42*sin(phase_age*6.))
 if phase_age<.61:return
 var kind=phase_kind
 # Current real player movement may obstruct destination since warning.
 # Never shove/overlap the owner or issue any contact on dimensional step.
 var commit=actor.native_phase_reseat(phase_target,phase_yaw)
 if commit:
  actual_phases+=1;last_phase_at=actor.global_position
  if kind=="turn":phase_turns+=1
  else:phase_repositions+=1
  actor._sound("whoosh",actor.global_position);phase_cooldown=2.3;next_attack=.46
 else:phase_cooldown=.9
 clear_phase(not commit)
func tick(p:Pet,dt:float)->void:
 if not is_instance_valid(actor) or not actor.active or not verify_native_owner(p,lease):return
 next_attack=maxf(0.,next_attack-dt);phase_cooldown=maxf(0.,phase_cooldown-dt)
 if phase_busy():_tick_phase(p,dt);return
 if actor.motion!="" or actor.yielded or actor.complete_review or p.menu_input_blocked:return
 # Genuine approaching owner must reach the actual source-derived arena.
 if p.global_position.distance_to(visit.room.native_arena.global_position)>8.:return
 var gap=p.global_position.distance_to(actor.global_position)
 var facing=actor.native_heading_for(p.global_position,actor.global_position)
 if gap>3.1 and phase_cooldown<=0.:
  if _begin_native_phase(p,false):return
 elif gap>=1.72 and phase_cooldown<=0. and is_finite(facing) and absf(angle_difference(actor.rotation.y,facing))>.62:
  if _begin_native_phase(p,true):return
 if gap<=2.75 and next_attack<=0. and actor._line_block(actor.global_position+Vector3.UP*.65,p.col.global_position).is_empty():
  if actor.begin_review_attack(p,lease):next_attack=2.45 if actor.remaining_contacts>3 else 2.05
