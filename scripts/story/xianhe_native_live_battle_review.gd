extends Node
## Exact owned local review; native movement/actual contact only, no reward.
const ACTOR="res://scripts/story/xianhe_native_live_flight_actor.gd"
const VISIT="res://scripts/story/xianhe_mirror_visit_runtime.gd"
var visit:Node
var main:Node
var actor:Node3D
var lease:RefCounted
var next_attack=.7
var flight_delay=.5
var attack_i=0
var mounted_count=0
var last_mount_failure=""
var last_retreat_contact=0

func setup(owner:Node)->Node:
 name="XianheExplicitNativeLiveBattleReview"
 visit=owner;main=owner.main
 return self
func authorizes_native_actor(body:Node,p:Node,slot:int,token:RefCounted)->bool:
 if not is_instance_valid(visit) or visit.get_script()==null or visit.get_script().resource_path!=VISIT or visit.battle_runtime!=self or not visit.visit_available() or visit._phase!="" or not visit.owns(p) or not is_instance_valid(actor) or body!=actor or actor.get_script()==null or actor.get_script().resource_path!=ACTOR or token==null or token!=lease or not is_instance_valid(visit.room) or actor.get_parent()!=visit.room or slot!=int(visit.active.get("slot",0)):return false
 if visit._campaign_visit():
  if not visit.campaign_available() or not visit.room.CAMPAIGN_MOUNT_READY:return false
 elif not OS.is_debug_build() or not visit.review:return false
 if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or get_tree().root.get_node_or_null("Main")!=main or not p.has_meta("xianhe_mirror_review") or p.global_position.distance_to(visit.REVIEW_ORIGIN)>260.:return false
 var pl=main.player(slot)
 return pl!=null and pl.pet==p and not pl.remote and not pl.leaving and Game.wallet_owner(p)==slot and Game.marty_disturbance.row(slot).has_talisman
func verify_native_owner(p:Node,token:RefCounted)->bool:
 return authorizes_native_actor(actor,p,int(visit.active.get("slot",0)),token)
func mount(p:Pet)->bool:
 if not visit.owns(p) or visit._phase!="" or is_instance_valid(actor):return false
 var source=load(ACTOR) as Script
 if source==null:return false
 lease=RefCounted.new()
 actor=source.new();actor.name="ActualNativeXianheLiveBattleReview";visit.room.add_child(actor)
 # Initial native lane position separated from current owner. 
 var candidates=[-811.,-823.,-817.]
 candidates.sort_custom(func(a,b):return visit.room.to_global(visit.room.deck_at(a)).distance_squared_to(p.global_position)>visit.room.to_global(visit.room.deck_at(b)).distance_squared_to(p.global_position))
 actor.global_position=visit.room.to_global(visit.room.deck_at(candidates[0]))
 var made=actor.setup_campaign(self,visit.room,p,int(visit.active.slot),lease) if visit._campaign_visit() else actor.setup_live_review(self,visit.room,p,int(visit.active.slot),lease)
 if not made:
  last_mount_failure=actor.last_setup_failure
  clear();return false
 visit.room.apply_review_layer(actor);mounted_count+=1;last_mount_failure=""
 next_attack=.7;flight_delay=.5;attack_i=0;last_retreat_contact=0
 return true
func use(p:Pet,slot:int)->String:
 if not authorizes_native_actor(actor,p,slot,lease) or not actor.active:return "unavailable"
 if not actor.yielded or actor.complete_review or actor.motion!="":return "busy"
 return "ok" if actor.use_talisman_review(p,lease,Game,true) else "too_far"
func clear()->void:
 if is_instance_valid(actor):actor.abort_review();actor.queue_free()
 actor=null;lease=null;next_attack=0.;flight_delay=0.
func tick(p:Pet,dt:float)->void:
 if not is_instance_valid(actor) or not actor.active or not verify_native_owner(p,lease):return
 next_attack=maxf(0.,next_attack-dt);flight_delay=maxf(0.,flight_delay-dt)
 if actor.motion!="" or actor.yielded or actor.complete_review or p.menu_input_blocked:return
 var gap=p.global_position.distance_to(actor.global_position)
 var z:float=actor._source_z(actor.global_position)
 var player_z:float=actor._source_z(p.global_position)
 # After actual successful owner pressure, briefly retreat through a
 # real native flight corridor if the owned player is dangerously close.
 # The original wingbeat is its visible anticipation. No contact is
 # granted during movement and an occupied path is never forced.
 if actor.achieved_contacts in [2,4] and actor.achieved_contacts>last_retreat_contact and flight_delay<=0. and gap<3.2:
  last_retreat_contact=actor.achieved_contacts
  var direction=signf(z-player_z)
  if absf(direction)>.1:
   var retreat=clampf(z+direction*5.6,-824.,-809.)
   if absf(retreat-z)>2.5 and actor.begin_bridge_flight(p,lease,retreat):
    flight_delay=2.65;next_attack=.65;return
 if gap>3.4 and flight_delay<=0.:
  # Move toward the real owner but never overlap or travel through its
  # body. begin_bridge_flight certifies every native swept source lane pose.
  var direction=signf(z-player_z)
  var target=clampf(player_z+direction*2.7,maxf(-824.,z-12.),minf(-809.,z+12.))
  if absf(target-z)>2.5 and actor.begin_bridge_flight(p,lease,target):
   flight_delay=2.8;next_attack=.5;return
  flight_delay=.55
 if gap<3.1 and next_attack<=0.:
  var role="wing" if attack_i%2==0 else "beak"
  # An unsafe turn leaves the genuine current native heading. The
  # authored attack may miss; never force orientation or fake a hit.
  actor.face_native_attack(p,role)
  if actor.begin_attack_review(role,p,lease):
   attack_i+=1;next_attack=1.9 if actor.remaining_contacts>3 else 1.65
