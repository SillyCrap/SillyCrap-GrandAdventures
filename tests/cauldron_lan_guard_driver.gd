extends RefCounted
## Native player-input QA controller for the shared five-HP Cauldron guardians.
## Reuses prior solo supported-stance method but favors inner dry stance and
## attempts genuine inward recovery after a real shove; never changes HP/body.
## No actor reposition, no direct attack/hit/receipt, no geometry edits.
static func ground(room:Node3D,p,enemy,local:Vector3)->bool:
 var space:=room.get_world_3d().direct_space_state
 var excludes:Array[RID]=[p.get_rid()]
 if is_instance_valid(enemy):excludes.append(enemy.get_rid())
 for off:Vector3 in [Vector3.ZERO,Vector3(.32,0,0),Vector3(-.32,0,0),Vector3(0,0,.32),Vector3(0,0,-.32)]:
  var at:=room.to_global(local+off)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.38,at-Vector3.UP*.52,1,excludes))
  if hit.is_empty() or hit.normal.y<.78 or absf(room.to_local(hit.position).y)>.12:return false
 return true
static func dry_guess(at:Vector3,center:Vector2)->bool:
 var v:=Vector2(at.x,at.z)
 return v.distance_to(center)<2.62 or (absf(at.x)>4.7 and absf(at.x)<8.65 and absf(at.z-13.)<.80) or Vector2(at.x,at.z-14.).length()<5.55 and Vector2(at.x,at.z-14.).length()>4.25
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
 owner.y=0.;foe.y=0.
 var best:=INF;var result:=Vector3.INF
 for distance:float in [1.05,1.30,1.55,1.80,1.95]:
  for j in 24:
   var dir:=Vector3(cos(TAU*float(j)/24.),0,sin(TAU*float(j)/24.))
   var at:=foe-dir*distance
   if Vector2(at.x,at.z).distance_to(center)>2.05:continue
   if not encounter._point(encounter.arenas[index],room.to_global(at),.05):continue
   var radial:=Vector2(at.x,at.z).distance_to(center)
   var delta:=owner.distance_to(at)+radial*1.35
   if delta>=best or not attack_lane(room,p,enemy,at,dir,center,distance+.30):continue
   if not attack_lane(room,p,enemy,at,dir,center):delta+=.85
   if delta>=best:continue
   # Move on a dry chord of the same native island, not across honey.
   if not ground(room,p,enemy,owner.lerp(at,.5)):continue
   best=delta;result=at
 return result
static func run(room:Node3D,p,encounter:Node,index:int,still_valid:Callable)->bool:
 var frames:Signal=p.get_tree().physics_frame
 var side:float=1. if index==1 else -1.
 var center:=Vector2(side*10.5,13.)
 var last_press:=-1000
 var stance:=Vector3.INF
 var previous_life:=-1
 for f in 4100:
  if not still_valid.call() or p.death_active or p.fainted:return false
  if encounter.defeated.has(index):p.forced={"move":Vector3.ZERO};return true
  var target=encounter.actors.get(index)
  if not is_instance_valid(target) or target.emerge_left>0.:
   p.forced={"move":Vector3.ZERO};await frames;continue
  var local:Vector3=room.to_local(p.global_position)
  var tl:Vector3=room.to_local(target.global_position)
  # Native island radius is 3.1m. A real gust can push the capsule to
  # its edge while still on actual rock. Permit genuine inward movement;
  # actual room fall/knockout remains authoritative and counts as failure.
  if local.y<-.28 or room.needs_recovery(p):
   print("CAULDRON LAN actual guard fell off native dry island; skill failed ",local);p.forced={"move":Vector3.ZERO};return false
  var radial:=Vector2(local.x,local.z).distance_to(center)
  if radial>2.05 or p.shoved_t>0.:
   var inward:Vector3=Vector3(center.x,0,center.y)-Vector3(local.x,0,local.z)
   # Aim for the nearer safe inside shoulder, not through the solid bell.
   var preferred:Vector3=Vector3(side*10.5,0,14.5 if local.z>13.0 else 11.5)
   var d:Vector3=preferred-Vector3(local.x,0,local.z)
   if d.length()>.05 and ground(room,p,target,Vector3(local.x,0,local.z)+d.normalized()*.42):inward=d
   p.forced={"move":room.global_basis*inward.normalized()*.8,"action":false,"action_held":false}
   await frames;continue
  var delta:Vector3=(target.global_position-p.global_position).slide(Vector3.UP)
  var aim:=delta.normalized();var local_aim:Vector3=room.global_basis.inverse()*aim
  var move:=Vector3.ZERO;var attack:=false
  if p.butt>0. or p.charging>0.:
   p.forced={"move":Vector3.ZERO,"action":false,"action_held":false};await frames;continue
  if p.winding:
   p.forced={"move":aim*.4,"action":false,"action_held":false};await frames;continue
  if f%12==0 or not stance.is_finite():stance=choose_stance(room,p,target,encounter,index,center)
  var can_strike:bool=delta.length()<1.95 and delta.length()>.55 and p.facing.slide(Vector3.UP).normalized().dot(aim)>.78 and p.is_on_floor() and encounter._point(encounter.arenas[index],p.global_position,.02) and not target.is_evading() and attack_lane(room,p,target,Vector3(local.x,0,local.z),local_aim,center,delta.length()+.30)
  if can_strike and f-last_press>30:
   attack=true;last_press=f;move=aim*.34
  elif target.windup_until>target.clock and delta.length()<2.65:
   # Evade toward the side with genuine supported dry island footing.
   var t:=Vector3(aim.z,0,-aim.x)
   var found:=false
   for dir:Vector3 in [t,-t,-aim]:
    var proposed:Vector3=local+room.global_basis.inverse()*dir*.75
    if Vector2(proposed.x,proposed.z).distance_to(center)<1.95 and ground(room,p,target,proposed):move=dir*.74;found=true;break
   if not found:move=Vector3.ZERO
  else:
   # When the guardian has retreated to the rim, lure it toward the
   # authored middle shoulder instead of charging at the edge.
   var goal:=stance if stance.is_finite() else Vector3(side*10.5,0,14.55 if index==1 else 11.45)
   var d:Vector3=(room.to_global(goal)-p.global_position).slide(Vector3.UP)
   if d.length()>.16:move=d.normalized()*clampf(d.length()*.68,.24,.67)
   elif delta.length()<1.90 and p.facing.dot(aim)<.84:move=aim*.32
  if move.length()>.05 and not ground(room,p,target,local+room.global_basis.inverse()*move.normalized()*.62):move=Vector3.ZERO;attack=false
  p.forced={"move":move,"action":attack,"action_held":false}
  if f%90==0 or target.life!=previous_life:
   print("CAULDRON native island guard ",index," tick=",f," actual hp=",target.life," stance=",stance," owner=",local," target=",tl," gap=",delta.length()," attack=",attack," owner hp=",encounter.health.get(1))
   previous_life=target.life
  await frames
 p.forced={"move":Vector3.ZERO};return false
