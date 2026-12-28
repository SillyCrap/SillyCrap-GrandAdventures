extends RefCounted
## Dockmaster Wu's lunch cover uses the existing ordinary dockhand
## routines and the original Lower wharf; no new prop or NPC, crane wage,
## route override, teleport, ferry fare, or movement input is created.
const CARRIER:=preload("res://scripts/quest_carrier_seats.gd")
const ID:="wu_lunch_cover"
const GIVER:="Dockmaster Wu"
const PORTER:="Porter Min"
# Exact existing DockFolk authored lower-deck route. The middle phase
# samples real movement beside this route, not a hidden waypoint to spawn.
const WU_HOME:=Vector3(50.9,32.0,-54.9)
const PICKUP:=Vector3(82.4,28.4,-81.0)
const UNLOAD:=Vector3(90.4,28.4,-81.0)
const REACH:=2.45
var q
var main
var _survey_deck:Node3D
var _survey_until:=0
var _survey_ok:=false
func setup(owner):
 q=owner;main=q.main;return self
func phase()->int:return int(q.schedule.accepted(ID).get("phase",-1))
func title()->String:return "Wu’s lunch cover"
func objective()->String:
 match phase():
  0:return "Go down to the rats’ wharf. Press interact beside Porter Min while he picks up his crate."
  1:return "Walk beside Min as he carries the crate along the lower wharf."
  2:return "Press interact beside Min while he unloads his crate."
 return "Return to Dockmaster Wu for two gold."
func _dock()->Node3D:
 if not is_instance_valid(main) or not is_instance_valid(main.get("level")):return null
 var ridge=main.level.get("ridge")
 if not is_instance_valid(ridge) or not ridge.is_resident():return null
 var dock= ridge.get("place")
 return dock if is_instance_valid(dock) and dock.is_inside_tree() and dock.name=="CloudDock" else null
func deck()->Node3D:
 var dock:=_dock()
 if not is_instance_valid(dock):return null
 var made:Variant=dock.get("made")
 if not made is Dictionary:return null
 var lower=made.get("Lower")
 return lower if is_instance_valid(lower) and dock.is_ancestor_of(lower) and lower.is_inside_tree() else null
func _ordinary_actor(label:String,home:Vector3,visible_now:=true):
 if not is_instance_valid(main) or not is_instance_valid(main.get("folk")) or not is_instance_valid(_dock()):return null
 var a=main.folk.by_name.get(label)
 if not is_instance_valid(a) or not a.is_inside_tree() or a.role!="dockhand" or a.char_name!=label or not a.home.is_equal_approx(home) or a.hidden_for_player or a.puppet:return null
 if visible_now and (not a.has_visual() or not a.is_visible_in_tree() or a.state in ["flung","down"]):return null
 return a
func giver():
 return _ordinary_actor(GIVER,WU_HOME)
func porter(visible_now:=true):
 var a=_ordinary_actor(PORTER,PICKUP,visible_now)
 if not is_instance_valid(a) or a.routine.size()!=3:return null
 for i in 2:
  var row:Variant=a.routine[i]
  if not row is Array or row.size()<3:return null
  if not row[0] is Vector3 or not row[0].is_equal_approx(PICKUP if i==0 else UNLOAD) or row[1]!=("dock_pickup" if i==0 else "dock_drop"):return null
 var parcel=a.extra.get("dock_parcel")
 if not is_instance_valid(parcel) or not a.is_ancestor_of(parcel) or not parcel.is_inside_tree():return null
 return a
func _near(p:Pet,a,reach:=REACH)->bool:
 if not is_instance_valid(a) or not is_instance_valid(p) or not p.is_on_floor():return false
 if p.global_position.distance_to(a.global_position)>reach or absf(p.global_position.y-a.global_position.y)>.85:return false
 var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.62,a.global_position+Vector3.UP*.62,1,[p.get_rid(),a.get_rid()])
 return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _deck_support(lower:Node3D)->bool:
 # Physically certify each sampled lane point against the actual original
 # lower wharf body, not the upper walkway over it or a guessed floor.
 if not is_instance_valid(lower):return false
 var space:=lower.get_world_3d().direct_space_state
 for part in [0.,.25,.5,.75,1.]:
  for side in [-.23,0.,.23]:
   var at:=PICKUP.lerp(UNLOAD,part)+Vector3(0,0,side)
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.42,at-Vector3.UP*.40,1))
   var body=hit.get("collider")
   if hit.is_empty() or not is_instance_valid(body) or (body!=lower and not lower.is_ancestor_of(body)) or hit.normal.y<.8 or absf(hit.position.y-at.y)>.30:return false
   var overhead:=space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position+Vector3.UP*.15,hit.position+Vector3.UP*1.20,1))
   if not overhead.is_empty():return false
 return true
func survey()->bool:
 var lower:=deck()
 if not is_instance_valid(lower):
  _survey_deck=null;_survey_ok=false;return false
 # Offer markers refresh every .15s and several players may share Wu.
 # Cache per real resident deck rather than repeating all raycasts.
 var now:=Time.get_ticks_msec()
 if lower!=_survey_deck or now>=_survey_until:
  _survey_deck=lower;_survey_until=now+1000;_survey_ok=_deck_support(lower)
 return _survey_ok
func offer_ready(p:Pet,a)->bool:
 return a==giver() and is_instance_valid(a) and is_instance_valid(p) and p.global_position.distance_to(a.global_position)<18. and is_instance_valid(porter(false)) and survey()
func _at_stop(a,index:int)->bool:
 # The base NPC routine can terminate a blocked walk after six seconds.
 # An at_stop flag alone is insufficient: require the actual authored
 # pickup/unload coordinates and native routine state.
 if not is_instance_valid(a) or a.routine_i!=index or a.extra.get("at_stop",false)!=true:return false
 var expected:=PICKUP if index==0 else UNLOAD
 return a.global_position.distance_to(expected)<1.10 and absf(a.global_position.y-expected.y)<.5
func _mid_route(p:Pet,a)->bool:
 if not is_instance_valid(a) or a.routine_i!=1 or a.extra.get("at_stop",false)==true or a.state!="walk" or not a.extra.dock_parcel.visible or not _near(p,a):return false
 var direction:=UNLOAD-PICKUP
 var along:=direction.normalized()
 var actor_fraction:float=(a.global_position-PICKUP).dot(direction)/direction.length_squared()
 var player_fraction:float=(p.global_position-PICKUP).dot(direction)/direction.length_squared()
 # Genuine same-floor loaded transit with the player moving forward.
 # Standstill, an upper floor, a return walk, or watching from far away
 # cannot clear the physical companion milestone.
 if actor_fraction<.25 or actor_fraction>.75 or player_fraction<.25 or player_fraction>.75:return false
 var lateral_p:Vector3=p.global_position-(PICKUP+direction*player_fraction)
 var lateral_a:Vector3=a.global_position-(PICKUP+direction*actor_fraction)
 if absf(lateral_p.z)>1.40 or absf(lateral_a.z)>.70 or absf(lateral_p.y)>.65 or absf(lateral_a.y)>.50:return false
 return p.velocity.dot(along)>.30
func _advance(p:Pet,old:int)->bool:
 if not q.schedule.set_phase(ID,CARRIER.owner(main,p),old,old+1,true):return false
 Anime.emote(p,"sparkle",.7);q._note(objective(),p)
 return true
func step(_dt:float)->void:
 if q.state.get(ID)!="on" or phase()!=1 or main.guest or not main.is_playing() or main.get("in_cutscene")==true:return
 var p:Pet=q._job_pet(ID)
 if not is_instance_valid(p) or not CARRIER.eligible(main,p,true) or not is_instance_valid(deck()):return
 # Actual moving leg only. All progress is already saved by the ordinary
 # seat-owned phase ledger; there are no new persistent world objects.
 var a=porter()
 if _mid_route(p,a):_advance(p,1)
func press(p:Pet)->bool:
 if main.guest or not main.is_playing() or main.get("in_cutscene")==true or not q._fresh(p) or not CARRIER.eligible(main,p,true):return false
 var seat:=CARRIER.owner(main,p)
 if seat<=0:return false
 var wu=giver()
 if q._can_offer(ID):
  if not _near(p,wu) or not offer_ready(p,wu) or q.schedule.offer(GIVER,true,true)!=ID or not q.schedule.accept(ID,seat,true,true):return false
  if q.state.get(ID)=="done":q._reset_job(ID,false)
  q.state[ID]="on";q.carrier_seat[ID]=seat;q.remote_claims[ID]=main.player(seat).remote
  q._seen[p]=p.last_interact_t
  wu.say(q.JOBS[ID].ask);wu.play_act();q._note(title()+": "+objective(),p)
  return true
 if q.state.get(ID)!="on" or q._job_pet(ID)!=p:return false
 var old:=phase()
 if old==0 or old==2:
  var a=porter()
  if not is_instance_valid(deck()) or not _near(p,a) or not _at_stop(a,0 if old==0 else 1):return false
  if not _advance(p,old):return false
  q._seen[p]=p.last_interact_t;p.play_sound("tap")
  return true
 if old!=3 or not _near(p,wu):return false
 if q.schedule.complete(ID,seat,true,true)!=q.JOBS[ID].pay:return false
 q._seen[p]=p.last_interact_t;q.state[ID]="done";q.completed_seats[ID]=seat
 q.done_count+=1;q.carrier_seat.erase(ID);q.carrier.erase(ID)
 wu.say(q.JOBS[ID].done);wu.play_act()
 Anime.emote(wu,"hearts",.85);Anime.emote(p,"sparkle",1.1)
 Game.add_gold(q.JOBS[ID].pay,seat);q._note(title()+" complete: +2 gold.",p)
 Sfx.play("bell",p.global_position,-4.,1.6,0.)
 return true
func target(slot:int):
 if q.state.get(ID)!="on" or q.carrier_seat.get(ID,0)!=slot:return null
 return _ordinary_actor(GIVER,WU_HOME,false) if phase()==3 else porter(false)
