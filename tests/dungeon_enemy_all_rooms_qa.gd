extends Node3D
const DIRECTOR=preload("res://scripts/dungeons/dungeon_enemy_encounter.gd")
const IDS=["hall_of_mirrors","mountain_of_knives","cauldron_of_reincarnation","dragon_kings_vault","weaver_maidens_loom"]
var passed:=0
var failed:=0
class Probe extends CharacterBody3D:
 var controlled=true
 var puppet=false
 var frozen=false
 var fainted=false
 var death_active=false
 var menu_input_blocked=false
 func can_return_to_checkpoint()->bool:return true
 func _ready():
  var s=BoxShape3D.new();s.size=Vector3(1.1,1.711789,1.1)
  var c=CollisionShape3D.new();c.shape=s;c.position.y=s.size.y*.5;add_child(c)
  collision_layer=2;collision_mask=1
 func _physics_process(dt):
  if not is_on_floor():velocity.y-=30.*dt
  move_and_slide()
 func gusted(_dir:Vector3,_speed:float):pass
 func set_injury_health(_h:int,_source:StringName):pass
 func clear_injury_health(_source:StringName):pass
 func die(_impact:Vector3,_hard:bool,_region:String)->bool:return false
func check(v:bool,label:String):
 if v:passed+=1;print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func frames(n:int):
 for i in n:await get_tree().physics_frame
func _ready():
 for id in IDS:
  var room=load("res://dungeons/"+id+".tscn").instantiate();add_child(room)
  var d=DIRECTOR.new();add_child(d)
  var p=Probe.new();add_child(p)
  # Real scene entry position from native script, not guessed.
  var entry:Vector3=room.entry_position()
  p.global_position=entry+Vector3.UP*.1
  await frames(8)
  var arenas=DIRECTOR.reviewed_arenas(id)
  check(d.begin_visit("scope_"+id,id,true,room,{1:p},arenas),id+" registered exact review markers")
  if not d.active:room.queue_free();d.queue_free();p.queue_free();await frames(2);continue
  await frames(150)
  check(d.actors.is_empty(),id+" no spawn in actual entry")
  for i in d.spawn_slots.size():
   var sp=d.spawn_slots[i];var a=arenas[sp.arena];var at=room.to_global(sp.at)
   check(d._supported(a,at,bool(sp.commander),[]),id+" native floor and capsule at anchor "+str(sp.at))
   # Pick a real supported trigger foot location in same arena, >=2.7m
   # from every unspawned anchor, without blocking its real floor/shape.
   var trigger=Vector3.INF
   for x in range(ceili(a.bounds.position.x*2.),floori(a.bounds.end.x*2.)+1):
    for z in range(ceili(a.bounds.position.y*2.),floori(a.bounds.end.y*2.)+1):
     var local=Vector3(x*.5,float(a.floor_y),z*.5)
     var wp=room.to_global(local)
     if wp.distance_to(at)<2.85:continue
     var excluded=false
     for other in d.spawn_slots:
      if int(other.arena)==int(sp.arena) and wp.distance_to(room.to_global(other.at))<2.7:excluded=true;break
     if excluded:continue
     var f=d._ground(wp,.5)
     if f.is_empty() or absf(f.position.y-wp.y)>.12:continue
     var exact=BoxShape3D.new();exact.size=Vector3(1.1,1.711789,1.1)
     var query=PhysicsShapeQueryParameters3D.new();query.shape=exact;query.collision_mask=1|8|(1<<22);query.transform=Transform3D(Basis.IDENTITY,f.position+Vector3.UP*(1.711789*.5+.055));query.exclude=[p.get_rid()]
     if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():continue
     trigger=f.position;break
    if trigger.is_finite():break
   check(trigger.is_finite(),id+" actual safe player trigger location")
   if trigger.is_finite():
    p.global_position=trigger+Vector3.UP*.05;p.velocity=Vector3.ZERO
    await frames(50)
    check(d.actors.has(i),id+" actual ordinary SnowEnemy spawned from native support")
    if d.actors.has(i):
     var actor=d.actors[i]
     check(actor.anim.has_animation("attack") and not actor.network_replica,id+" original enemy rig/attack on correct native island")
  check(not d.may_claim_reward(),id+" ongoing actors keep combat receipt blocked")
  d.end_visit();room.queue_free();d.queue_free();p.queue_free();await frames(3)
 print("DUNGEON_ALL_ROOMS_NATIVE ",passed,"/",passed+failed)
 get_tree().quit(0 if failed==0 else 1)
