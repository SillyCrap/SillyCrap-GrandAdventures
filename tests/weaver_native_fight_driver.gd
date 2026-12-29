extends RefCounted
## Native player-input QA controller for a genuine Weaver workshop landing.
## No actor reposition, no direct attack/hit/receipt, no geometry edits.
static func ground(room:Node3D,p,enemy,local:Vector3)->bool:
 var space:=room.get_world_3d().direct_space_state
 var excludes:Array[RID]=[p.get_rid()]
 if is_instance_valid(enemy):excludes.append(enemy.get_rid())
 for off:Vector3 in [Vector3.ZERO,Vector3(.32,0,0),Vector3(-.32,0,0),Vector3(0,0,.32),Vector3(0,0,-.32)]:
  var at:=room.to_global(local+off)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.38,at-Vector3.UP*.52,1,excludes))
  if hit.is_empty() or hit.normal.y<.78 or absf(room.to_local(hit.position).y-local.y)>.12:return false
 return true
static func dry_guess(at:Vector3,center:Vector2)->bool:
 return Vector2(at.x,at.z).distance_to(center)<4.25
static func attack_lane(room:Node3D,p,enemy,at:Vector3,dir:Vector3,center:Vector2,reach:=4.0)->bool:
 # Quick butt stops on verified native contact; actual close committed
 # contact may use the supported path to the opponent with .35m margin.
 # Prefer full safe miss lanes when available, but the player can risk
 # a short timed strike just like ordinary island play.
 for j in 9:
  if not dry_guess(at+dir*(reach*float(j)/8.),center):return false
 for j in 9:
  if not ground(room,p,enemy,at+dir*(reach*float(j)/8.)):return false
 return true
static func choose_stance(room:Node3D,p,enemy,encounter:Node,index:int,center:Vector2)->Vector3:
 var owner:Vector3=room.to_local(p.global_position);var foe:Vector3=room.to_local(enemy.global_position)
 var floor_y:float=encounter.arenas[index].floor_y
 owner.y=floor_y;foe.y=floor_y
 var best:=INF;var result:=Vector3.INF
 for distance:float in [1.05,1.30,1.55,1.80]:
  for j in 24:
   var dir:=Vector3(cos(TAU*float(j)/24.),0,sin(TAU*float(j)/24.))
   var at:=foe-dir*distance
   if Vector2(at.x,at.z).distance_to(center)>4.10:continue
   if not encounter._point(encounter.arenas[index],room.to_global(at),.05):continue
   var delta:=owner.distance_to(at)
   if delta>=best or not attack_lane(room,p,enemy,at,dir,center,distance+.30):continue
   if not attack_lane(room,p,enemy,at,dir,center):delta+=.85
   if delta>=best:continue
   # Move on a dry chord of the same native island, not across honey.
   if not ground(room,p,enemy,owner.lerp(at,.5)):continue
   best=delta;result=at
 return result
static func run(room:Node3D,p,encounter:Node,index:int,still_valid:Callable)->bool:
 var frames:Signal=p.get_tree().physics_frame
 var spec:Dictionary=encounter.arenas[index]
 var center:Vector2=spec.bounds.get_center()
 var floor_y:float=spec.floor_y
 var last_press:=-1000
 var stance:=Vector3.INF
 var previous_life:=-1
 for f in 2800:
  if not still_valid.call() or p.death_active or p.fainted:return false
  if encounter.defeated.has(index):p.forced={"move":Vector3.ZERO};return true
  var target=encounter.actors.get(index)
  if not is_instance_valid(target) or target.emerge_left>0.:
   p.forced={"move":Vector3.ZERO};await frames;continue
  var local:Vector3=room.to_local(p.global_position)
  var tl:Vector3=room.to_local(target.global_position)
  if local.y<floor_y-.28 or not spec.bounds.grow(.45).has_point(Vector2(local.x,local.z)):
   print("WEAVER actual guard player left native dry island; skill failed ",local);p.forced={"move":Vector3.ZERO};return false
  local.y=floor_y
  var delta:Vector3=(target.global_position-p.global_position).slide(Vector3.UP)
  var aim:=delta.normalized();var local_aim:Vector3=room.global_basis.inverse()*aim
  var move:=Vector3.ZERO;var attack:=false
  if p.butt>0. or p.charging>0.:
   p.forced={"move":Vector3.ZERO,"action":false,"action_held":false};await frames;continue
  if p.winding:
   p.forced={"move":aim*.4,"action":false,"action_held":false};await frames;continue
  if f%12==0 or not stance.is_finite():stance=choose_stance(room,p,target,encounter,index,center)
  var can_strike:bool=delta.length()<1.75 and delta.length()>.55 and p.facing.slide(Vector3.UP).normalized().dot(aim)>.84 and p.is_on_floor() and encounter._point(encounter.arenas[index],p.global_position,.02) and not target.is_evading() and attack_lane(room,p,target,Vector3(local.x,floor_y,local.z),local_aim,center,delta.length()+.30)
  if can_strike and f-last_press>30:
   attack=true;last_press=f;move=aim*.34
  elif target.windup_until>target.clock and delta.length()<2.3:
   # Evade toward the side with genuine supported dry island footing.
   var t:=Vector3(aim.z,0,-aim.x)
   var found:=false
   for dir:Vector3 in [t,-t,-aim]:
    var proposed:Vector3=local+room.global_basis.inverse()*dir*.75
    if Vector2(proposed.x,proposed.z).distance_to(center)<3.95 and ground(room,p,target,proposed):move=dir*.48;found=true;break
   if not found:move=Vector3.ZERO
  else:
   # When the guardian has retreated to the rim, lure it toward the
   # authored middle shoulder instead of charging at the edge.
   var goal:=stance if stance.is_finite() else Vector3(center.x,floor_y,center.y)
   var d:Vector3=(room.to_global(goal)-p.global_position).slide(Vector3.UP)
   if d.length()>.16:move=d.normalized()*clampf(d.length()*.48,.24,.48)
   elif delta.length()<1.90 and p.facing.dot(aim)<.84:move=aim*.32
  if move.length()>.05 and not ground(room,p,target,local+room.global_basis.inverse()*move.normalized()*.62):move=Vector3.ZERO;attack=false
  p.forced={"move":move,"action":attack,"action_held":false}
  if f%90==0 or target.life!=previous_life:
   print("WEAVER native island guard ",index," tick=",f," actual hp=",target.life," stance=",stance," owner=",local," target=",tl," gap=",delta.length()," attack=",attack," owner hp=",encounter.health.get(1))
   previous_life=target.life
  await frames
 p.forced={"move":Vector3.ZERO};return false
