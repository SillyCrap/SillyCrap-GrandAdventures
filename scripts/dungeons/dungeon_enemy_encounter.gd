extends Node3D
## Visit-scoped adapter for the actual ordinary SnowEnemy actors. No Tarot or
## capture models, no world enemy director edits, no checkpoint or reward grant.
## Caller owns the authenticated room visit and final physical pickup.
const ENEMY=preload("res://scripts/snow_enemy.gd")
const PROFILES={
 "hall_of_mirrors":{"count":2,"hardness":1,"pace":1.10,"push":4.3,"breath":.55,"style":"mirror guardian"},
 "mountain_of_knives":{"count":2,"hardness":1,"pace":1.13,"push":4.6,"breath":.60,"style":"refuge wind pressure"},
 "cauldron_of_reincarnation":{"count":2,"hardness":2,"pace":1.08,"push":4.6,"breath":.65,"style":"bell guardians"},
 "dragon_kings_vault":{"count":2,"hardness":2,"pace":1.10,"push":4.8,"breath":.70,"style":"raft and bridge pressure"},
 "weaver_maidens_loom":{"count":3,"hardness":1,"pace":1.12,"push":4.5,"breath":.60,"style":"workshop and gallery patrol"}
}
## Independently surveyed source room-local marker candidates. They do
## not activate campaign sites; coordinator explicitly supplies reviewed
## arenas and the current room instance. All are on stable existing land.
## No attack or spawn at initial entry, moving bridge, raft, lever, or reward.
static func reviewed_arenas(id:String)->Array[Dictionary]:
 match id:
  "hall_of_mirrors":
   return [{"bounds":Rect2(-10.5,20.,21.,8.),"floor_y":0.,"anchors":[Vector3(-8.4,0,21.1),Vector3(8.4,0,25.6)],"protected":[Rect2(-2.,20.,4.,8.)]}]
  "mountain_of_knives":
   return [
    {"bounds":Rect2(-4.6,16.8,9.2,5.9),"floor_y":0.,"anchors":[Vector3(-2.7,0,20.2)],"protected":[Rect2(-1.15,16.8,2.3,5.9)]},
    {"bounds":Rect2(-4.6,38.2,9.2,5.8),"floor_y":0.,"anchors":[Vector3(3.3,0,40.2)],"protected":[Rect2(-2.,38.2,4.,5.8)]}
   ]
  "cauldron_of_reincarnation":
   # Both dry bell islands, never the entry deck or narrow hot crossing.
   return [
    {"bounds":Rect2(-13.25,10.1,5.4,5.8),"floor_y":0.,"anchors":[Vector3(-11.9,0,11.5)],"protected":[Rect2(-11.1,12.4,1.2,1.2),Rect2(-9.0,11.6,1.15,2.8)]},
    {"bounds":Rect2(7.85,10.1,5.4,5.8),"floor_y":0.,"anchors":[Vector3(11.9,0,14.5)],"protected":[Rect2(9.9,12.4,1.2,1.2),Rect2(7.85,11.6,1.15,2.8)]}
   ]
  "dragon_kings_vault":
   return [{"bounds":Rect2(-5.,13.75,10.,5.1),"floor_y":0.,"anchors":[Vector3(3.35,0,15.),Vector3(3.5,0,17.8)],"protected":[Rect2(-1.85,13.75,3.7,5.1),Rect2(-5.,14.5,2.6,3.6)]}]
  "weaver_maidens_loom":
   # Three different energized workshop landings, not moving bridges or
   # the shuttle altar. Incoming/outgoing deck ends remain protected.
   return [
    {"bounds":Rect2(-18.3,2.7,8.6,8.6),"floor_y":0.,"anchors":[Vector3(-15,0,9)],"protected":[Rect2(-13.2,3.8,2.4,2.4),Rect2(-11.,2.7,1.3,8.6)]},
    {"bounds":Rect2(-5.3,-8.3,10.6,10.6),"floor_y":1.,"anchors":[Vector3(-2,1,1)],"protected":[Rect2(2.3,-2.7,2.4,2.4),Rect2(-5.3,-1.8,1.4,2.7),Rect2(3.9,-4.3,1.4,2.6)]},
    {"bounds":Rect2(11.7,-7.3,8.6,8.6),"floor_y":2.,"anchors":[Vector3(15,2,0)],"protected":[Rect2(12.3,-7.2,2.4,2.4),Rect2(11.7,-4.3,1.4,2.6)]}
   ]
 return []

const ENTRY_GRACE:=2.0
const HIT_COOLDOWN:=1.40
const PUSH_TAG_SECONDS:=6.0
const FLOOR_MASK:=1
const BODY_MASK:=1|8|(1<<22)
const MAX_SEATS:=5
var authority:=false
var visit_key:=""
var profile_id:=""
var profile:Dictionary={}
var room:Node3D
var arenas:Array[Dictionary]=[]
var seats:Dictionary={}
var active:=false
var started:=false
var complete:=false
var clock:=0.
var age:=0.
var actors:Dictionary={}
var health:Dictionary={}
var hit_after:Dictionary={}
var attack_after:Dictionary={}
var attack_owner:Dictionary={}
var push_until:Dictionary={}
var dead_seats:Dictionary={}
var combat_falling:Dictionary={}
var defeated:Dictionary={}
var next_spawn:=0.
var revision:=0
var received_revision:=-1
var seat_ready:Callable
var actor_ready:Callable
var spawn_slots:Array[Dictionary]=[]
var _failure:=""
signal combat_complete(visit:String)
signal participant_knockout(seat:int,visit:String)

## Explicit trusted coordinator boundary; never an RPC or guest claim.
## Each arena is local to room: {bounds:Rect2, floor_y:float,
## anchors:Array[Vector3], protected:Array[Rect2], commanders:Array[int]}.
## Do not supply anchors near entry/exit or a moving traversal mechanism.
func begin_visit(key:String,id:String,owner_is_host:bool,room_node:Node3D,seat_bodies:Dictionary,reviewed_arenas:Array,ready:Callable=Callable(),seen:Callable=Callable())->bool:
 if active or not is_instance_valid(room_node) or key.is_empty() or not PROFILES.has(id):return false
 if seat_bodies.is_empty() or seat_bodies.size()>MAX_SEATS or reviewed_arenas.is_empty():return false
 var count:=0
 var valid:Array[Dictionary]=[]
 for a in reviewed_arenas:
  if not a is Dictionary or not a.get("bounds") is Rect2 or not a.get("anchors") is Array or not a.get("protected",[]) is Array:return false
  if a.bounds.size.x<3. or a.bounds.size.y<3. or a.anchors.is_empty():return false
  for p in a.anchors:
   if not p is Vector3 or not p.is_finite() or not a.bounds.grow(-.65).has_point(Vector2(p.x,p.z)):return false
   for q in a.get("protected",[]):
    if not q is Rect2 or q.grow(.75).has_point(Vector2(p.x,p.z)):return false
   count+=1
  valid.append(a.duplicate(true))
 if count<int(PROFILES[id].count):return false
 for slot in seat_bodies:
  if not slot is int or slot<1 or slot>MAX_SEATS or not seat_bodies[slot] is CharacterBody3D:return false
 authority=owner_is_host;visit_key=key;profile_id=id;profile=PROFILES[id].duplicate(true);room=room_node
 arenas=valid;seats=seat_bodies.duplicate();seat_ready=ready;actor_ready=seen
 active=true;started=false;complete=false;clock=0.;age=0.;revision=0;received_revision=-1;next_spawn=ENTRY_GRACE;_failure=""
 for slot in seats:health[slot]=3
 for ix in arenas.size():
  var a=arenas[ix]
  for j in a.anchors.size():
   if spawn_slots.size()>=int(profile.count):break
   spawn_slots.append({"arena":ix,"at":a.anchors[j],"commander":j in a.get("commanders",[])})
 return true

## Trusted room-group admission after actual native host arrival. Existing
## guardians, health, defeat state and cooldowns are never restarted.
func add_group_seat(slot:int,body:CharacterBody3D,key:String)->bool:
 if not authority or not active or key!=visit_key or slot<1 or slot>MAX_SEATS or seats.has(slot) or seats.size()>=MAX_SEATS or not is_instance_valid(body) or not body.is_inside_tree() or body.get_world_3d()!=room.get_world_3d():return false
 for prior in seats.values():
  if prior==body:return false
 if body.get("controlled")!=true or body.get("puppet")==true or body.get("death_active")==true:return false
 seats[slot]=body;health[slot]=3
 hit_after[slot]=clock+ENTRY_GRACE;attack_after[slot]=clock+ENTRY_GRACE
 if body.has_method("set_injury_health"):body.set_injury_health(3,_injury_source())
 revision+=1
 return true

func update_seat(slot:int,body:CharacterBody3D)->bool:
 if not authority or not active or not seats.has(slot) or not is_instance_valid(body):return false
 # Character switches keep the same seat and health; dead seat cannot
 # revive by changing selected hero. The outside visit coordinator clears.
 var prior=seats[slot]
 if is_instance_valid(prior) and prior!=body and prior.has_method("clear_injury_health"):prior.clear_injury_health(_injury_source())
 seats[slot]=body
 return true

## Host-only grouped character replacement: keep the same encounter seat,
## injury, attack lane, cooldown, knockback/fall provenance and target.
## Do not recreate a seat or heal by swapping heroes.
func handoff_group_seat(slot:int,old:CharacterBody3D,next:CharacterBody3D,key:String)->bool:
 if not authority or not active or key!=visit_key or not is_instance_valid(old) or not is_instance_valid(next) or old==next or seats.get(slot)!=old or dead_seats.has(slot) or combat_falling.has(slot) or int(health.get(slot,0))<=0:return false
 if not next.is_inside_tree() or next.get_world_3d()!=room.get_world_3d() or next.get("controlled")!=true or next.get("puppet")==true or next.get("death_active")==true or next.get("roster_dormant")==true or old.get("controlled")==true:return false
 for id in seats:
  if int(id)!=slot and seats[id]==next:return false
 if old.has_method("clear_injury_health"):old.clear_injury_health(_injury_source())
 seats[slot]=next
 if complete:
  if next.has_method("clear_injury_health"):next.clear_injury_health(_injury_source())
 elif next.has_method("set_injury_health"):next.set_injury_health(int(health[slot]),_injury_source())
 for enemy in actors.values():
  if is_instance_valid(enemy) and enemy.target==old:enemy.target=next
 revision+=1
 return true

func remove_seat(slot:int)->void:
 if not authority or not seats.has(slot):return
 var body=seats[slot]
 if is_instance_valid(body) and body.has_method("clear_injury_health"):body.clear_injury_health(_injury_source())
 seats.erase(slot);health.erase(slot);hit_after.erase(slot);attack_after.erase(slot);attack_owner.erase(slot);push_until.erase(slot);dead_seats.erase(slot);combat_falling.erase(slot)
 if seats.is_empty():end_visit()

func end_visit()->void:
 for slot in seats:
  var body=seats[slot]
  if is_instance_valid(body) and body.has_method("clear_injury_health"):body.clear_injury_health(_injury_source())
 for body in actors.values():
  if is_instance_valid(body):body.queue_free()
 actors.clear();seats.clear();health.clear();hit_after.clear();attack_after.clear();attack_owner.clear();push_until.clear();dead_seats.clear();combat_falling.clear();defeated.clear();spawn_slots.clear();arenas.clear()
 active=false;started=false;complete=false;authority=false;visit_key="";profile_id="";profile.clear();_failure=""

func may_claim_reward()->bool:
 # Final pickup caller additionally checks the real scene puzzle/receipt.
 return active and authority and started and complete and defeated.size()==spawn_slots.size() and not spawn_slots.is_empty()
func status()->Dictionary:
 return {"visit":visit_key,"active":active,"started":started,"complete":complete,"defeated":defeated.size(),"required":spawn_slots.size(),"health":health.duplicate(),"failure":_failure}
func _playing()->bool:return active and authority and is_instance_valid(room)
func _injury_source()->StringName:return StringName("dungeon_combat:"+visit_key)
func _seat(p:Node3D)->int:
 for slot in seats:
  if seats[slot]==p:return slot
 return 0
func _eligible(p:Node3D)->bool:
 if not _playing() or not is_instance_valid(p) or not p is CharacterBody3D:return false
 var slot:=_seat(p)
 if slot==0 or dead_seats.has(slot):return false
 if not p.has_method("can_return_to_checkpoint") or not p.can_return_to_checkpoint():return false
 if p.get("controlled")!=true or p.get("puppet")==true or p.get("frozen")==true or p.get("fainted")==true or p.get("death_active")==true or p.get("menu_input_blocked")==true:return false
 return not seat_ready.is_valid() or bool(seat_ready.call(slot,p))
func _seen(actor:Node3D,p:Node3D)->bool:
 return not actor_ready.is_valid() or bool(actor_ready.call(_seat(p),actor))
func _index(actor:Node3D)->int:
 for id in actors:
  if actors[id]==actor:return id
 return -1
func camera_threat_for(actor:Node3D,p:Node3D,guest:bool)->bool:
 if guest:return active and not authority and _seat(p)>0 and _index(actor)>=0 and actor.network_replica and actor.zone_id==visit_key
 return _belongs(actor) and _eligible(p) and _seen(actor,p) and _point(_arena_for(actor),p.global_position)
func _belongs(actor:Node3D)->bool:
 return _playing() and is_instance_valid(actor) and _index(actor)>=0 and not actor.network_replica and actor.life>0 and actor.zone_id==visit_key
func _arena_for(actor:Node3D)->Dictionary:
 var i:=_index(actor)
 if i<0 or i>=spawn_slots.size():return {}
 return arenas[int(spawn_slots[i].arena)]
func _point(a:Dictionary,at:Vector3,margin:=0.)->bool:
 if a.is_empty() or not is_instance_valid(room):return false
 var p:=room.to_local(at);var uv:=Vector2(p.x,p.z)
 if not a.bounds.grow(-margin).has_point(uv) or absf(p.y-float(a.get("floor_y",0.)))>2.5:return false
 for exclusion in a.get("protected",[]):
  if exclusion.grow(margin).has_point(uv):return false
 return true
func _ground(at:Vector3,max_rise:=1.2,walkable:=true)->Dictionary:
 if not is_inside_tree():return {}
 var exclude:Array[RID]=[]
 for actor in actors.values():
  if is_instance_valid(actor):exclude.append(actor.get_rid())
 for p in seats.values():
  if is_instance_valid(p):exclude.append(p.get_rid())
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*max_rise,at-Vector3.UP*max_rise,FLOOR_MASK,exclude)
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty() or (walkable and hit.normal.y<.72):return {}
 return hit
func _empty(at:Vector3,big:bool,exclude:Array[RID])->bool:
 var sh:=CapsuleShape3D.new();sh.radius=.42 if big else .39;sh.height=1.72 if big else 1.05
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.collision_mask=BODY_MASK;q.exclude=exclude;q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(sh.height*.5+.045))
 return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func _supported(a:Dictionary,at:Vector3,big:bool,exclude:Array[RID])->bool:
 if not _point(a,at,.45):return false
 var h:=_ground(at,.9)
 if h.is_empty() or absf(h.position.y-at.y)>.6 or not _empty(h.position,big,exclude):return false
 for off in [Vector3(.36,0,0),Vector3(-.36,0,0),Vector3(0,0,.36),Vector3(0,0,-.36)]:
  var q:=_ground(h.position+off,.6)
  if q.is_empty() or absf(q.position.y-h.position.y)>.24:return false
 return true

func _physics_process(dt:float)->void:
 if not _playing():return
 clock+=dt;age+=dt
 if not complete and age>=ENTRY_GRACE and clock>=next_spawn:
  _admit_spawn()
 for slot in seats:
  var p=seats[slot]
  if not is_instance_valid(p) or dead_seats.has(slot):continue
  if combat_falling.has(slot) or (push_until.has(slot) and clock<=float(push_until[slot]) and room.to_local(p.global_position).y<float(_lowest_floor())-2.5):handle_fall(p)
 if started and not complete and defeated.size()==spawn_slots.size():
  complete=true;combat_complete.emit(visit_key)
  for p in seats.values():
   if is_instance_valid(p) and p.has_method("clear_injury_health"):p.clear_injury_health(_injury_source())
func _lowest_floor()->float:
 var y:=INF
 for a in arenas:y=minf(y,float(a.get("floor_y",0.)))
 return y if is_finite(y) else 0.
func _admit_spawn()->void:
 # Only when an actual admitted participant has reached the combat arena.
 # No entity spawns during entry, exit lane, transit or puzzle-only areas.
 var spawned_this_tick:=false
 for i in spawn_slots.size():
  if actors.has(i) or defeated.has(i):continue
  var spec=spawn_slots[i];var a=arenas[int(spec.arena)];var at:=room.to_global(spec.at)
  var present:=false;var near:=false
  for p in seats.values():
   if not _eligible(p):continue
   var local:=room.to_local(p.global_position)
   if a.bounds.has_point(Vector2(local.x,local.z)) and absf(local.y-float(a.get("floor_y",0.)))<1.2:present=true
   if p.global_position.distance_to(at)<2.7:near=true
  if not present or near:continue
  if not _supported(a,at,bool(spec.commander),[]):_failure="authored combat anchor currently obstructed; retry";continue
  var hit:=_ground(at,.9)
  var actor=ENEMY.new().build(self,visit_key,Vector3.ZERO,bool(spec.commander),seats.size())
  # Current original model, emergence, native attack, hit and defeat clips.
  actor.maximum_life+=int(profile.hardness);actor.life=actor.maximum_life
  actor.pace*=float(profile.pace)
  actor.retire_after_defeat=false
  actor.name="DungeonGuardian_%s"%i
  actor.position=to_local(hit.position);actor.origin=hit.position
  actors[i]=actor;add_child(actor)
  started=true;spawned_this_tick=true;_failure="";revision+=1
 if spawned_this_tick:next_spawn=clock+.7
 else:next_spawn=clock+.45

func closest_target(id:String,at:Vector3)->Node3D:
 if id!=visit_key or not _playing():return null
 var best:Node3D=null;var gap:=12.
 for slot in seats:
  var p=seats[slot]
  if not _eligible(p):continue
  # Same authored combat island only; never follow an actor down bridge,
  # reward lane or into exit paths. Actor must itself have been admitted.
  for actor in actors.values():
   if not _belongs(actor) or actor.global_position.distance_to(at)>.06:continue
   if not _point(_arena_for(actor),p.global_position) or not _seen(actor,p):continue
   var d:float=p.global_position.distance_to(at)
   if d<gap:gap=d;best=p
 return best
func safe_movement(actor:Node3D,aim:Vector3)->bool:
 if not _belongs(actor) or aim.length()<.001:return false
 var at:Vector3=actor.global_position+aim.slide(Vector3.UP).normalized()*.46
 return _supported(_arena_for(actor),at,actor.commander,[actor.get_rid()])
func safe_combat_advance(actor:Node3D,aim:Vector3,target:Node3D)->bool:
 if not _belongs(actor) or not _eligible(target) or not _point(_arena_for(actor),target.global_position) or aim.length()<.001:return false
 var at:Vector3=actor.global_position+aim.slide(Vector3.UP).normalized()*.40
 return _supported(_arena_for(actor),at,actor.commander,[actor.get_rid(),target.get_rid()])
func clear_strike(actor:Node3D,target:Node3D)->bool:
 var q:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.6,target.global_position+Vector3.UP*.6,BODY_MASK,[actor.get_rid(),target.get_rid()])
 return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func visible_threat(actor:Node3D)->Dictionary:
 # Same visible committed Pet ram/facing cues used by the source world
 # director. Only read authenticated participant body state, never input.
 if not _belongs(actor):return {}
 var nearest:=5.
 var best:Dictionary={}
 for p in seats.values():
  if not _eligible(p) or not _seen(actor,p) or not _point(_arena_for(actor),p.global_position) or not p.has_method("_snow_ram_begin"):continue
  var delta:Vector3=actor.global_position-p.global_position
  var flat:=delta.slide(Vector3.UP);var gap:=flat.length()
  if gap<1.35 or gap>=nearest or absf(delta.y)>.55:continue
  var face:Vector3=p.facing.slide(Vector3.UP).normalized()
  if face.dot(flat.normalized())<.66:continue
  var winding:bool=p.winding
  var bottle:bool=p.snow_ram_kind=="bottle" and p._casey_arc>=0.
  var committed:bool=(p.snow_ram_kind=="charge" and p.charging>0.) or (p.snow_ram_kind=="butt" and p.butt>0.) or (p.snow_ram_kind=="scoot" and p.scooting) or (p.snow_ram_kind=="glide" and p.glide>0.) or (p.snow_ram_kind=="slug_check" and p.power_t<p._snow_slug_ram_until)
  var moving:Vector3=p.velocity.slide(Vector3.UP)
  if not winding and not bottle and (not committed or moving.dot(flat.normalized())<2.):continue
  var epoch:int=p.snow_ram_epoch+(1 if winding else 0)
  if epoch<=0:continue
  nearest=gap;best={"player":p,"epoch":epoch,"toward":-flat.normalized()}
 return best
func safe_evasion(actor:Node3D,direction:Vector3,travel:float)->bool:
 if not _belongs(actor) or travel<=0.:return false
 var n:=maxi(1,ceili(travel/.30))
 for i in range(1,n+1):
  if not _supported(_arena_for(actor),actor.global_position+direction.normalized()*travel*float(i)/n,actor.commander,[actor.get_rid()]):return false
 for other in actors.values():
  if other!=actor and _belongs(other) and other.is_evading() and other.global_position.distance_to(actor.global_position)<5.:return false
 return true
func claim_attack_window(actor:Node3D,target:Node3D,duration:float)->bool:
 if not _belongs(actor) or not _eligible(target) or not _seen(actor,target) or not _point(_arena_for(actor),target.global_position):return false
 if actor.emerge_left>0. or actor.burrow_left>0. or actor.is_stomp_stunned() or actor.is_evading() or actor.clock<actor.evade_recover_until or actor.defense_recovering():return false
 var slot:=_seat(target)
 if clock<float(attack_after.get(slot,0.)):return false
 for other in actors.values():
  if other!=actor and _belongs(other) and other.target==target and (other.windup_until>0. or other._roll_live() or other._staff_live() or other.punch_live()):return false
 attack_after[slot]=clock+clampf(duration,.35,3.5)+float(profile.breath)
 attack_owner[slot]=_index(actor)
 return true

func accept_enemy_strike(actor:Node3D,target:Node3D,direction:Vector3,force:float)->bool:
 if not _belongs(actor) or not _eligible(target) or not _seen(actor,target) or not _point(_arena_for(actor),target.global_position):return false
 if actor.emerge_left>0. or actor.burrow_left>0. or actor.is_stomp_stunned() or actor.is_evading() or actor.clock<actor.evade_recover_until or actor.defense_recovering():return false
 var slot:=_seat(target)
 if int(attack_owner.get(slot,-1))!=_index(actor) or clock>float(attack_after.get(slot,0.)) or clock<float(hit_after.get(slot,0.)):return false
 if target.global_position.distance_to(actor.global_position)>(2.5 if actor.punch_live() else actor.reach+.15) or not clear_strike(actor,target):return false
 var delta:=target.global_position-actor.global_position
 var push:=direction.slide(Vector3.UP).normalized()
 if push.length()<.1 or (delta.slide(Vector3.UP).length()>.1 and push.dot(delta.slide(Vector3.UP).normalized())<.35):return false
 var hp:=int(health.get(slot,3))
 if hp<=0:return false
 if target.has_method("defend_enemy_contact") and target.defend_enemy_contact(actor):
  attack_owner.erase(slot)
  hit_after[slot]=clock+.12
  return true
 hp-=1;health[slot]=hp;hit_after[slot]=clock+HIT_COOLDOWN;attack_owner.erase(slot);push_until[slot]=clock+PUSH_TAG_SECONDS
 if target.has_method("set_injury_health"):target.set_injury_health(hp,_injury_source())
 if hp==0:
  if not _knockout(target,push*maxf(force,1.),actor.commander and actor._staff_live() or actor.punch_live()):
   health[slot]=1
   if target.has_method("set_injury_health"):target.set_injury_health(1,_injury_source())
   return false
 elif target.has_method("gusted"):
  # The actual Pet.gusted movement keeps collision and produces a finite
  # shove rather than a teleport or direct position edit. Native rails
  # stop it; an unguarded edge can drop the target on normal gravity.
  target.gusted(push,float(profile.push))
 elif target.has_method("knocked"):target.knocked(push*force,false)
 return true

func _knockout(p:Node3D,impact:Vector3,heavy:bool)->bool:
 var slot:=_seat(p)
 if slot==0 or dead_seats.has(slot) or not p.has_method("die"):return false
 if not p.die(impact,heavy,"dungeon_"+profile_id):return false
 dead_seats[slot]=true;health[slot]=0;push_until.erase(slot);attack_owner.erase(slot);combat_falling.erase(slot)
 participant_knockout.emit(slot,visit_key)
 return true
## Call this before room-specific puzzle hazard recovery. Only a recent
## legitimate encounter hit can convert a fall to outside-kettle death.
func handle_fall(p:Node3D,authored_hazard:bool=false)->bool:
 if not _playing() or not is_instance_valid(p):return false
 var slot:=_seat(p)
 if slot==0:return false
 if dead_seats.has(slot):return true
 if not combat_falling.has(slot):
  if not push_until.has(slot) or clock>float(push_until[slot]):return false
  if not authored_hazard and room.to_local(p.global_position).y>_lowest_floor()-2.5:return false
  combat_falling[slot]=true
 # If native checkpoint admission is temporarily unavailable, keep the
 # combat death pending rather than silently puzzle-teleporting the actor.
 _knockout(p,Vector3.ZERO,false)
 return true
func accept_player_seed(actor:Node3D,shot:Node)->bool:
 if not is_instance_valid(shot) or shot.get_script()!=preload("res://scripts/spicy_jui.gd"):return false
 var source:Node3D=shot.pet
 if not _belongs(actor) or not _eligible(source) or not _seen(actor,source) or not _point(_arena_for(actor),source.global_position):return false
 if not shot.claim(actor,self) or not actor.take_seed(source,shot.direction):return false
 if actor.life<=0:defeated[_index(actor)]=true;revision+=1
 return true
func accept_player_ram(actor:Node3D,source:Node3D,direction:Vector3,force:float,epoch:int)->bool:
 if not _belongs(actor) or not _eligible(source) or not _seen(actor,source) or not _point(_arena_for(actor),source.global_position) or actor.emerge_left>0. or actor.burrow_left>0. or force<.9 or epoch<=0:return false
 var d:=actor.global_position-source.global_position
 if d.length()>3. or absf(d.y)>1.6 or (d.slide(Vector3.UP).length()>.15 and direction.slide(Vector3.UP).normalized().dot(d.slide(Vector3.UP).normalized())<.25):return false
 if not clear_strike(actor,source) or not actor.take_ram(source,direction,epoch):return false
 if actor.life<=0:defeated[_index(actor)]=true;revision+=1
 return true
func accept_player_stomp(actor:Node3D,source:CharacterBody3D,slide:int,contact:int,previous_feet:Vector3,approach_y:float)->bool:
 return _belongs(actor) and _eligible(source) and _seen(actor,source) and _point(_arena_for(actor),source.global_position) and actor.emerge_left<=0. and actor.burrow_left<=0. and actor.is_player_top_contact(source,slide,contact,previous_feet,approach_y) and actor.take_stomp()
func can_body_check(source:Node3D)->bool:
 if not _eligible(source):return false
 for a in arenas:
  if _point(a,source.global_position):return true
 return false
## Host snapshots reuse the original actor's bounded native visual row.
## Transport remains the existing authoritative room coordinator; no
## unauthenticated RPC or client-side damage decisions in this node.
func snapshot()->Dictionary:
 if not _playing():return {}
 revision+=1
 var rows:Array=[]
 for id in actors:
  var actor=actors[id]
  if is_instance_valid(actor):rows.append([id,actor.commander,actor.network_row()])
 return {"visit":visit_key,"revision":revision,"rows":rows,"complete":complete}
func apply_host_snapshot(packet:Dictionary)->bool:
 # Must only be dispatched by authenticated existing host transport.
 if not active or authority or packet.get("visit","")!=visit_key or not packet.get("revision") is int or int(packet.revision)<=received_revision:return false
 if not packet.get("rows") is Array or packet.rows.size()>spawn_slots.size():return false
 var ids={}
 for item in packet.rows:
  if not item is Array or item.size()!=3 or not item[0] is int or item[0]<0 or item[0]>=spawn_slots.size() or ids.has(item[0]) or not item[1] is bool or item[1]!=bool(spawn_slots[item[0]].commander) or not item[2] is Array or item[2].size()!=14:return false
  if not item[2][0] is Vector3 or not item[2][0].is_finite() or not item[2][1] is Transform3D or not item[2][1].is_finite():return false
  ids[item[0]]=true
 received_revision=int(packet.revision)
 for item in packet.rows:
  var id:int=item[0]
  if not actors.has(id):
   var actor=ENEMY.new().build(self,visit_key,Vector3.ZERO,item[1],seats.size())
   actor.make_network_replica();actor.name="DungeonGuardianReplica_%s"%id;actors[id]=actor;add_child(actor)
  actors[id].apply_network_row(item[2],received_revision)
 for id in actors.keys():
  if not ids.has(id):
   if is_instance_valid(actors[id]):actors[id].queue_free()
   actors.erase(id)
 complete=packet.get("complete",false)==true
 return true
