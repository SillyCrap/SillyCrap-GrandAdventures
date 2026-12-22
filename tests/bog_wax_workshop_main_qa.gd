extends SceneTree
## Native assembled Main, real heroes and original public deck collision.
var game
var house:Node3D
var crew:Node3D
var display:Node3D
var pets:Array=[]
var space:PhysicsDirectSpaceState3D
var res:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var excl:Array[RID]=[]
 for pet in pets:excl.append(pet.get_rid())
 for attempt in 8:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.4,p-Vector3.UP*2.8,1,excl)
  var h:=space.intersect_ray(ray)
  if h.is_empty():return Vector3.INF
  if h.collider is StaticBody3D:return h.position
  excl.append(h.collider.get_rid())
 return Vector3.INF
func walk(p:CharacterBody3D,target:Vector3)->bool:
 var prev:=p.global_position;var closest:=INF;var last:=0
 for i in 380:
  var d:Vector3=(target-p.global_position).slide(Vector3.UP)
  if d.length()<.29 and absf(p.global_position.y-target.y)<.5:
   p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":d.normalized()}
  await physics_frame
  if p.global_position.distance_to(prev)>1.75 or res[p]>0 or p.has_meta("passing"):
   printerr("BOG unwanted transfer ",p.char_name);return false
  prev=p.global_position
  if d.length()<closest-.025:closest=d.length();last=i
  if i-last>130:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():hits.append(str(p.get_slide_collision(j).get_collider().get_path()))
 printerr("BOG route stall ",p.char_name," ",p.global_position," -> ",target," ",hits);return false
func bone_pose(actor:Node3D)->Array[Quaternion]:
 var sk:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
 var a:Array[Quaternion]=[]
 for i in sk.get_bone_count():a.append(sk.get_bone_pose_rotation(i))
 return a
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for i in 45:await physics_frame
 var bog=game.level.valley.bog
 house=bog.get_node("WillowBankHamlet/WaxWeighHouse")
 display=house.get_node("WaxWorkshopGoods")
 crew=game.folk.get_node_or_null("BogWaxCrew")
 pets=[game.player(1).pet,game.player(2).pet]
 space=root.world_3d.direct_space_state
 if not is_instance_valid(crew) or crew.workers.size()!=3 or crew.awake or display.active or display.counter_lamp.visible:
  printerr("BOG missing or always active crew");quit(2);return
 if not is_instance_valid(game.level.get_node_or_null("HoneyBogDryJunctionFire")):
  printerr("BOG missing original fire");quit(2);return
 for label in ["Old Croaker","Lily","Hopsworth","Sir Ribbington","Gloop","Bogdan"]:
  if not game.folk.by_name.has(label):printerr("BOG missing old frog ",label);quit(2);return
 for n in crew.workers:
  if game.folk.all.has(n) or game.folk.by_name.has(n.char_name) or n.is_in_group("folk") or n.collision_layer!=0 or n.visible or n.anim.active:
   printerr("BOG local worker escaped sleep/network scope ",n.char_name);quit(2);return
 print("BOG native local crew dormant; six original frogs preserved")
 # Prove the old visual-only solid counter now has native collision and
 # the actual center aisle remains physically open.
 var ray:=PhysicsRayQueryParameters3D.create(house.to_global(Vector3(-.99,.90,.7)),house.to_global(Vector3(-.99,.90,-.7)),1)
 var hit:=space.intersect_ray(ray)
 if hit.is_empty() or hit.collider.name!="SolidWaxCounter":printerr("BOG counter not solid ",hit);quit(3);return
 var route:Array[Vector3]=[Vector3(.36,-.5,5.6),Vector3(.36,-.48,4.5),Vector3(.36,-.1,3.5),Vector3(.36,.28,2.5),Vector3(.36,.30,1.45),Vector3(.40,.30,.60)]
 for k in 2:
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(0,3,0)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  var from:=floor_at(house.to_global(route[0]))
  if not from.is_finite():printerr("BOG route start missing");quit(3);return
  p.global_position=from+Vector3.UP*.13;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO};p.frozen=false
  for i in 12:await physics_frame
  if p.global_position.distance_to(from)>1.0:printerr("BOG initial stage failed ",p.char_name);quit(3);return
  res[p]=0;p.respawned.connect(func():res[p]+=1)
  for spot in route:
   var dest:=floor_at(house.to_global(spot))
   if not dest.is_finite() or not await walk(p,dest):quit(4);return
  print("BOG ROUTE ",p.char_name," walked from bank to open wax counter")
  if k==0:
   var originals:Dictionary={};var starts:Dictionary={};var seen_motion:Dictionary={};var seen_jobs:Dictionary={}
   for n in crew.workers:
    originals[n]=bone_pose(n);starts[n]=n.global_position;seen_motion[n]=0;seen_jobs[n]={}
   var swing_min:=INF;var swing_max:=-INF;var stable:=true
   for i in 950:
    await physics_frame
    if i%10!=0:continue
    swing_min=minf(swing_min,display.beam.rotation.z);swing_max=maxf(swing_max,display.beam.rotation.z)
    for pan in display.pans:
     if absf(pan.rotation.z+display.beam.rotation.z)>.002:stable=false
    for n in crew.workers:
     var pose:=bone_pose(n);var before:Array=originals[n];var moved:=0.
     for j in pose.size():moved=maxf(moved,pose[j].angle_to(before[j]))
     if moved>.02:seen_motion[n]+=1
     originals[n]=pose;seen_jobs[n][n.routine_i]=true
     var loc:=house.to_local(n.global_position)
     if loc.y<.19 or loc.y>1.3 or absf(loc.x)>2.05 or loc.z < -1.25 or loc.z>2.62:
      printerr("BOG worker left solid porch ",n.char_name," ",loc);quit(6);return
   if not crew.awake or not display.counter_lamp.visible or swing_max-swing_min<.05 or not stable or display.swing_samples<30:
    printerr("BOG balance not animated/level ",swing_min," ",swing_max);quit(6);return
   for n in crew.workers:
    print("BOG WORKER ",n.char_name," rig motions ",seen_motion[n]," visited jobs ",seen_jobs[n].size()," spoken ",n.spoken)
    if seen_motion[n]<8 or seen_jobs[n].size()<2:printerr("BOG worker failed motion routine ",n.char_name);quit(6);return
   print("BOG BALANCE swing ",swing_min," to ",swing_max," level pans and 3 native routines")
  var back:Array=route.duplicate();back.reverse()
  for spot in back.slice(1):
   var dest:=floor_at(house.to_global(spot))
   if not dest.is_finite() or not await walk(p,dest):quit(4);return
  if res[p]!=0:printerr("BOG checkpoint respawn");quit(4);return
  print("BOG ROUTE ",p.char_name," returned to original bank no jumps/respawn")
  p.forced={"move":Vector3.ZERO}
 for p in pets:p.frozen=true;p.global_position=Vector3(0,3,0)
 for i in 70:await physics_frame
 if crew.awake or display.active or display.counter_lamp.visible or not crew.workers.all(func(n):return not n.visible and not n.anim.active):
  printerr("BOG crew or scale remains active at distance");quit(7);return
 print("BOG WAX WORKSHOP PASS 3 native workers sleep, animated scale, two physical routes")
 game.queue_free();await process_frame;quit(0)
