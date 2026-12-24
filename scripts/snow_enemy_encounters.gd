extends Node3D
## Rare, finite snow ambushes on upper hiking routes. No guaranteed battle
## at spawn, no attacks during title/pause/transport/online guest replication.
## Local co-op only until these new actors are explicitly included in NetCoop
## snapshots; do not let invisible host enemies knock guest players.
const ENEMY := preload("res://scripts/snow_enemy.gd")
# Actual upper-mountain trail windows from HighMountain.TRAIL, avoiding the
# authored pads, towns, docks and major bridges. Raycast still verifies ground.
const WINDOWS := [
 Rect2(65.0,-289.0,73.0,33.0),
 Rect2(-162.0,-493.0,36.0,35.0)
]
var main: Node3D
var high: Node3D
var pack: Array[Node3D]=[]
var elapsed:=0.0
var next_check:=32.0
var empty_time:=0.0
var rng:=RandomNumberGenerator.new()

func setup(main_: Node3D) -> Node3D:
 main=main_
 high=main.level.high
 name="SnowEnemyEncounters"
 rng.randomize()
 return self

func _physics_process(dt: float) -> void:
 if not is_instance_valid(main) or not is_instance_valid(high):return
 if not _playing():
  if not pack.is_empty():_despawn()
  return
 pack=pack.filter(func(e):return is_instance_valid(e) and not e.is_queued_for_deletion())
 if not pack.is_empty():
  if _active_nearby():
   empty_time=0.0
  else:
   empty_time+=dt
   if empty_time>8.0:_despawn()
  return
 elapsed+=dt
 if elapsed<next_check:return
 elapsed=0.0
 next_check=rng.randf_range(36.0,68.0)
 for seat in main.players:
  var p:Node3D=seat.pet
  if is_local_player(p) and _window(p.global_position):
   if try_spawn(p):
    next_check=rng.randf_range(75.0,120.0)
    return

func _playing() -> bool:
 return main.state==1 and not main.guest and (main.net==null or main.net.mode==0)

func is_local_player(p: Node3D) -> bool:
 if not is_instance_valid(p) or not _playing():return false
 for seat in main.players:
  if seat.pet==p and not seat.remote and not seat.leaving:
   return (not main.has_method("menu_for") or not main.menu_for(seat.slot)) and not p.frozen and not p.fainted and not p.has_meta("dolphin_ride") and not p.has_meta("jade_incline_ride")
 return false

func _window(at: Vector3) -> bool:
 for bounds in WINDOWS:
  if bounds.has_point(Vector2(at.x,at.z)):
   for fire in main.level.campfires:
    if is_instance_valid(fire) and fire.global_position.distance_to(at)<23.0:return false
   return true
 return false

func closest_target(at: Vector3) -> Node3D:
 var best:Node3D
 var d:=14.0
 for seat in main.players:
  var p:Node3D=seat.pet
  if not is_local_player(p):continue
  var distance:=p.global_position.distance_to(at)
  if distance<d:
   best=p
   d=distance
 return best

func _active_nearby() -> bool:
 for actor in pack:
  if is_instance_valid(actor) and is_instance_valid(closest_target(actor.global_position)):return true
 return false

func _despawn() -> void:
 for actor in pack:
  if is_instance_valid(actor):actor.queue_free()
 pack.clear()
 empty_time=0.0

func _ground(at:Vector3, max_rise:=2.0) -> Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*max_rise,at-Vector3.UP*max_rise,1)
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty():return {}
 # Exact HighMountain.Ground collision surface, not a roof, dock, bridge,
 # player, powerup or prop. This is important in the multilayer mountain.
 if hit.collider!=high.get_node_or_null("Ground") or hit.normal.y<.84:return {}
 return hit

func _empty(at:Vector3, radius:float=.48) -> bool:
 var shape:=CapsuleShape3D.new()
 shape.radius=radius
 shape.height=1.35
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=shape
 q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*.82)
 q.collision_mask=1
 return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func safe_movement(at:Vector3, aim:Vector3) -> bool:
 var ahead:=at+aim.normalized()*.65
 var hit:=_ground(ahead,.8)
 return not hit.is_empty() and absf(hit.position.y-at.y)<.75

func clear_strike(actor:Node3D,target:Node3D) -> bool:
 var q:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.6,target.global_position+Vector3.UP*.6,1,[actor.get_rid(),target.get_rid()])
 return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func try_spawn(player:Node3D) -> bool:
 # Exactly two round Pom-Eyes plus one General, or nothing. Never a partial
 # spawn in an uneven cliff or within another player/collision volume.
 if not pack.is_empty() or not is_local_player(player) or not _window(player.global_position):return false
 var at:=player.global_position
 for trial in range(8):
  var angle:=rng.randf_range(0.0,TAU)
  var forward:=Vector3(cos(angle),0,sin(angle))
  var side:=Vector3(-forward.z,0,forward.x)
  var center:=at+forward*7.3
  var locations:Array[Vector3]=[]
  for sample in [center-side*1.8,center+side*1.8,center+forward*1.5]:
   var hit:=_ground(sample,2.8)
   if hit.is_empty():break
   var grounded:Vector3=hit.position
   if not _window(grounded) or not _empty(grounded):break
   # Require a walkable, continuously supported path towards the players.
   var safe:=true
   var last:=grounded
   for j in range(1,7):
    var step:=grounded.lerp(at,float(j)/7.0)
    var step_hit:=_ground(step,2.8)
    if step_hit.is_empty() or absf(step_hit.position.y-last.y)>1.15:
     safe=false
     break
    last=step_hit.position
   if not safe:break
   locations.append(grounded+Vector3.UP*.02)
  if locations.size()!=3:continue
  for i in 3:
   var enemy:=ENEMY.new().build(self,locations[i],i==2)
   add_child(enemy,true)
   pack.append(enemy)
  empty_time=0.0
  return true
 return false
