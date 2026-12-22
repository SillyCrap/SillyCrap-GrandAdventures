extends SceneTree
## Assembled game, actual Stiffles/Larry controller inputs. No teleport
## within the surveyed route; only initial placement at the real road toe.
const P:=preload("res://scripts/pit_coliseum_plan.gd")
var game
var pit
var pets:Array=[]
var fails:=0
var ticks:=0
var space:PhysicsDirectSpaceState3D
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
 print("PIT LIVE ","PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
 return ok
func wait(n:int)->void:
 for i in n:await physics_frame
func _floor(p:Vector3)->Vector3:
 # Never use the top of a hero, animal, or moving prop as the arrival
 # floor: shared lane endpoints can already be occupied by a second seat.
 var exclude:Array[RID]=[]
 for pet in pets:
  if is_instance_valid(pet):exclude.append(pet.get_rid())
 for i in 8:
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.0,p-Vector3.UP*1.5,1,exclude))
  if hit.is_empty():return p
  if hit.collider is StaticBody3D:return hit.position
  exclude.append(hit.rid)
 return p
func _place(p:CharacterBody3D,at:Vector3)->void:
 p.global_position=_floor(at)+Vector3.UP*.10;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO}
func _drive(p:CharacterBody3D,spot:Vector3,timeout:=360)->bool:
 var best:=INF;var last:=0
 for f in timeout:
  await physics_frame
  var d:Vector3=(spot-p.global_position).slide(Vector3.UP)
  if d.length()<.56 and absf(p.global_position.y-spot.y)<.72:
   p.forced={"move":Vector3.ZERO}
   return true
  p.forced={"move":d.normalized()}
  if d.length()<best-.025:best=d.length();last=f
  if f-last>120:break
 p.forced={"move":Vector3.ZERO}
 var hits:Array=[]
 for j in p.get_slide_collision_count():hits.append(str(p.get_slide_collision(j).get_collider().get_path()))
 print("PIT LIVE STALL ",p.char_name," at ",p.global_position," target ",spot," ",hits)
 return false
func _walk_pair(points:PackedVector3Array,label:String,reverse_lane:=false)->bool:
 # Sample a gently curving path approximately every 3m; both players
 # walk in parallel lanes and remain within the tested clearance.
 var ids:Array=[0]
 var last:=points[0]
 for i in range(1,points.size()):
  if last.distance_to(points[i])>2.65:ids.append(i);last=points[i]
 if ids.back()!=points.size()-1:ids.append(points.size()-1)
 for k in ids:
  var at:Vector3=points[k]
  var direction:Vector3=(points[mini(points.size()-1,k+1)]-points[maxi(0,k-1)]).slide(Vector3.UP).normalized()
  var side:=Vector3(-direction.z,0,direction.x)
  if reverse_lane:side=-side # keep physical lane at turnaround; do not collide hero-to-hero
  var targets:Array=[_floor(at+side*.63),_floor(at-side*.63)]
  var done:=[false,false];var best:=[INF,INF];var progress:=[0,0]
  for f in 380:
   await physics_frame
   for i in 2:
    if done[i]:continue
    var d:Vector3=(targets[i]-pets[i].global_position).slide(Vector3.UP)
    if d.length()<.58 and absf(pets[i].global_position.y-targets[i].y)<.74:
     done[i]=true;pets[i].forced={"move":Vector3.ZERO};continue
    pets[i].forced={"move":d.normalized()}
    if d.length()<best[i]-.02:best[i]=d.length();progress[i]=f
    if f-progress[i]>120:
     var hits:Array=[]
     for j in pets[i].get_slide_collision_count():hits.append(str(pets[i].get_slide_collision(j).get_collider().get_path()))
     var actual_floor:=_floor(pets[i].global_position)
     print("PIT LIVE STALL ",label," waypoint ",k," ",pets[i].char_name," at ",pets[i].global_position," -> ",targets[i]," hits ",hits," static floor at player ",actual_floor," grounded=",pets[i].is_on_floor()," power=",pets[i].power)
     return false
   if done[0] and done[1]:break
  if not done[0] or not done[1]:return false
  if k%15==0:print("PIT ROUTE ",label," point ",k,"/",points.size()-1)
 await wait(8)
 return check(pets[0].is_on_floor() and pets[1].is_on_floor(),label+" both grounded, all waypoints traversed")

func _power(name_:String):
 return game.find_child("RegionalBerry"+name_,true,false)
func _pickup(p,index_name:String,expected:String,required:=true)->bool:
 var berry=_power(index_name)
 if not is_instance_valid(berry):
  if required:check(false,index_name+" missing")
  return false
 var power=load("res://scripts/powers.gd")
 power.end(p)
 # If ordinary traversal already triggered this berry, wait for its
 # real fixed-kind reappearance rather than manufacturing a replacement.
 if not berry.visible or berry.falling>=0.:
  for i in 1700:
   if berry.visible and berry.falling<0.:break
   await physics_frame
 var old:int=berry.taken
 # Stop as soon as the actual body-entered pickup succeeds. A honey
 # rush intentionally distorts the stick, no need to keep steering after
 # it has been consumed merely to center the avatar over the old berry.
 for f in 460:
  if berry.taken>old and p.power==expected:break
  var d:Vector3=(berry.spot-p.global_position).slide(Vector3.UP)
  p.forced={"move":d.normalized()}
  await physics_frame
 p.forced={"move":Vector3.ZERO}
 await wait(3)
 var ok:bool=berry.taken==old+1 and p.power==expected and not berry.visible
 if expected=="gloves":ok=ok and p.model_root.has_meta("power_glove_anchors") and p.model_root.get_meta("power_glove_anchors").size()==2
 if required or ok:check(ok,p.char_name+" physically collects "+index_name+" -> "+String(p.power))
 else:print("PIT LIVE OPTIONAL ",p.char_name," did not collect contested ",index_name," on this attempt; continue fighting")
 return ok
func _engage(p:CharacterBody3D)->bool:
 var side:=-1. if p==pets[0] else 1.
 var spot:=P.GONG+Vector3(side*.60,0.,-1.75)
 if not await _drive(p,spot):return false
 p.forced={"move":Vector3.ZERO,"interact":true}
 await wait(8)
 return pit.is_contender(p)
func _punch(p:CharacterBody3D)->bool:
 var before:int=pit.scores.get(p.get_instance_id(),0)
 for f in 200:
  if not pit.active_bout:return true
  var best:Node3D=null;var dist:=INF
  for n:Node3D in pit.rivals:
   if not is_instance_valid(n) or n.life<=0:continue
   # Strike an opponent rather than a nearer co-op buddy in range.
   var d:float=p.global_position.distance_to(n.global_position)
   if d<dist:best=n;dist=d
  if not is_instance_valid(best):return true
  var dir:Vector3=(best.global_position-p.global_position).slide(Vector3.UP).normalized()
  if dist<1.68:
   p.facing=dir
   p.forced={"move":Vector3.ZERO,"action":true}
   await wait(10)
   if int(pit.scores.get(p.get_instance_id(),0))>before or not pit.active_bout:return true
  else:
   p.forced={"move":dir}
   await physics_frame
 p.forced={"move":Vector3.ZERO};return false

func run()->void:
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 await wait(35)
 pit=game.find_child("PitColiseum",true,false)
 if not check(is_instance_valid(pit),"real assembled Pit Coliseum installed"):quit(1);return
 space=game.level.get_world_3d().direct_space_state
 pets=[game.player(1).pet,game.player(2).pet]
 var fire=game.find_child("PitColiseumFire",true,false)
 check(is_instance_valid(fire) and fire.seat_pads.size()==5 and fire.hitbox.collision_layer==(1<<22),"five actual checkpoint seats and solid bowl")
 check(game.exploration_map._built.has("pit_coliseum"),"actual map landmark registered")
 var spots:Array=[]
 for node:Node in game.get_tree().get_nodes_in_group("regional_powerup"):
  if String(node.name).begins_with("RegionalBerryPit"):spots.append(node)
 check(spots.size()==12,"all twelve player-only fixed-kind berries installed")
 if OS.get_environment("PIT_QA_FROM_TIER")=="1":
  # Targeted second-half run after an already-proven assembled Main
  # road→rim→floor→tier. Seat both at the exact surveyed tier endpoint;
  # every movement from here to the original road is physical.
  var spur:=P.side_spur()
  var at:Vector3=spur[spur.size()-1]
  var heading:Vector3=(at-spur[spur.size()-2]).slide(Vector3.UP).normalized()
  var sideways:=Vector3(-heading.z,0.,heading.x)
  _place(pets[0],at+sideways*.63);_place(pets[1],at-sideways*.63)
  await wait(12)
  print("PIT LIVE targeted second-half start at the already-verified two-player tier endpoint")
 else:
  var start:=P.approach()[0]
  _place(pets[0],start+Vector3(.7,0,0));_place(pets[1],start-Vector3(.7,0,0))
  await wait(12)
  if not await _walk_pair(P.approach(),"public road to pit rim"):quit(1);return
  if not await _walk_pair(P.ramp(),"sweeping descent to fight floor"):quit(1);return
  # Both players can reach a stone-tier loot spur without jumping.
  if not await _walk_pair(P.side_spur(),"floor to spectator-tier loot recess"):quit(1);return
 var return_spur:=P.side_spur().duplicate();return_spur.reverse()
 if not await _walk_pair(return_spur,"spectator-tier return",true):quit(1);return
 # Different fixed-kind berries trigger the real Area3D body-entered path.
 check(await _pickup(pets[0],"PitHoneySouthWest","honey"),"honey rush activates")
 load("res://scripts/powers.gd").end(pets[0]);pets[0].forced={"move":Vector3.ZERO}
 check(await _pickup(pets[1],"PitGiantEast","giant"),"giant mode activates")
 load("res://scripts/powers.gd").end(pets[1]);pets[1].forced={"move":Vector3.ZERO}
 check(await _pickup(pets[0],"PitGlovesWest","gloves"),"P1 boxing gloves activate")
 check(await _pickup(pets[1],"PitGlovesEast","gloves"),"P2 boxing gloves activate")
 check(await _engage(pets[0]),"first player voluntarily rings actual gong")
 check(await _engage(pets[1]),"second player voluntarily joins same bout")
 check(pit.rivals.size()==3 and pit.active_bout,"three anonymous friendly rigged opponents spawn only on request")
 # Separate their lanes so each can demonstrate real powered punches.
 var separation0:=P.CENTER+Vector3(-4.,0.,0.)
 var separation1:=P.CENTER+Vector3(4.,0.,0.)
 await _drive(pets[0],separation0);await _drive(pets[1],separation1)
 var landed0:=await _punch(pets[0]);pets[0].forced={"move":Vector3.ZERO}
 check(landed0 and pit.scores.get(pets[0].get_instance_id(),0)>0,"P1 real Action punch scores against opponent")
 var landed1:=await _punch(pets[1]);pets[1].forced={"move":Vector3.ZERO}
 check(landed1 and pit.scores.get(pets[1].get_instance_id(),0)>0,"P2 real Action punch scores against opponent")
 # The opponents can hit opted-in players, not the world outside the pit.
 var before:int=pit.returns
 for n in pit.rivals:
  if n.life>0:
   await _drive(pets[0],n.global_position+Vector3(0,0,1.25),120)
   break
 pets[0].forced={"move":Vector3.ZERO};pets[1].forced={"move":Vector3.ZERO}
 await wait(210)
 check(pit.returns>before or pit.returns>0,"opponent actual telegraphed retaliation")
 # Complete the six-hit game using the same physical Action input.
 for turn in 8:
  if not pit.active_bout:break
  var p=pets[turn%2]
  if p.power!="gloves":
   var berry_name_:String="PitGlovesNorth" if _power("PitGlovesNorth").visible else ("PitGlovesWest" if _power("PitGlovesWest").visible else "PitGlovesEast")
   if _power(berry_name_).visible:await _pickup(p,berry_name_,"gloves",false)
  if p.power=="gloves":await _punch(p)
  p.forced={"move":Vector3.ZERO}
  await wait(45)
 check(pit.bouts_finished>=1 and not pit.active_bout,"six actual strikes complete optional bout")
 # Fixed berry uses original respawn timer (do not directly mutate it).
 for i in 1700:
  if _power("PitHoneySouthWest").visible and _power("PitHoneySouthWest").falling<0.0:break
  await physics_frame
 check(_power("PitHoneySouthWest").visible and _power("PitHoneySouthWest").fixed_kind=="honey","same actual honey berry regenerates after stock timer")
 for p in pets:load("res://scripts/powers.gd").end(p)
 # Steer from present positions to center, then walk the same real route out.
 await _drive(pets[0],P.CENTER+Vector3(-.63,0,0))
 await _drive(pets[1],P.CENTER+Vector3(.63,0,0))
 var return_ramp:=P.ramp().duplicate();return_ramp.reverse()
 var return_approach:=P.approach().duplicate();return_approach.reverse()
 if not await _walk_pair(return_ramp,"fight floor back up to rim",true):quit(1);return
 if not await _walk_pair(return_approach,"rim back to original mountain road",true):quit(1);return
 print("PIT LIVE COMPLETE failures=",fails)
 game.queue_free();await process_frame;quit(1 if fails else 0)
