extends SceneTree
## Production Main: the actual Wind-Bell cast and two physical players walking
## the full hoofway to the windmill, then returning without jumping.
const CENTER := Vector3(-72,79,-486)
var game:Node
var fort:Node3D
var herd:Array=[]
var start_positions:Array[Vector3]=[]
var travelled:Array[float]=[]
var grounded:Array[int]=[]
var walked:Array[int]=[]
var samples:=0
var ticks:=0
func _initialize()->void:call_deferred("run")
func require(ok:bool,label:String)->bool:
 print("WIND-BELL COW ","PASS " if ok else "FAIL ",label)
 if not ok:quit(1)
 return ok
func step()->void:
 await physics_frame
 ticks+=1
 if ticks%12!=0:return
 samples+=1
 for i in herd.size():
  var n:CharacterBody3D=herd[i]
  travelled[i]=maxf(travelled[i],n.global_position.distance_to(start_positions[i]))
  if n.is_on_floor():grounded[i]+=1
  if n.cur_anim in ["walk","run"] and Vector2(n.velocity.x,n.velocity.z).length()>.18:walked[i]+=1
func place(p:CharacterBody3D,at:Vector3)->void:
 p.global_position=Vector3(at.x,game.level.high.land_face_y(at.x,at.z)+.16,at.z)
 p.velocity=Vector3.ZERO
 p.set("forced",{"move":Vector3.ZERO})
func walk_pair(pets:Array,point:Vector3,axis:Vector3,caption:String)->bool:
 var targets:Array[Vector2]=[Vector2(point.x+axis.x*.63,point.z+axis.z*.63),Vector2(point.x-axis.x*.63,point.z-axis.z*.63)]
 var best:=[INF,INF]
 var last:=[0,0]
 var done:=[false,false]
 for f in 1600:
  await step()
  for j in 2:
   if done[j]:continue
   var p:CharacterBody3D=pets[j]
   var d:=targets[j]-Vector2(p.global_position.x,p.global_position.z)
   if d.length()<.26:
    p.set("forced",{"move":Vector3.ZERO})
    done[j]=true
    continue
   var stride:=clampf(d.length()*.60,.22,1.)
   var aim:=d.normalized()*stride
   p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
   if d.length()<best[j]-.015:
    best[j]=d.length();last[j]=f
   if f-last[j]>135:
    var hits:Array=[]
    for k in p.get_slide_collision_count():hits.append(str(p.get_slide_collision(k).get_collider().get_path()))
    return require(false,"%s P%d stall pos=%s aim=%s hits=%s"%[caption,j+1,p.global_position,targets[j],hits])
  if done[0] and done[1]:
   return require(pets[0].is_on_floor() and pets[1].is_on_floor(),caption+" both physically grounded")
 return require(false,caption+" timeout")
func run()->void:
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 30: await physics_frame
 fort=game.find_child("WindBellFortress",true,false)
 if not require(is_instance_valid(fort) and fort.casts.size()==10,"ten real inhabitants spawn in production Wind-Bell"):return
 herd=fort.casts
 var names:Array[String]=[]
 var look_ids:Array[int]=[]
 var tasks:Array[String]=[]
 var originals:Array[String]=["Bellkeeper Baozi","Auntie Buttercup","Moss Hoof","Copper Nose"]
 for n:CharacterBody3D in herd:
  if not require(n.role=="cowfolk" and n.char_name!="Carl" and game.folk.by_name.get(n.char_name)==n and n.has_meta("windbell_cow") and n.model.scene_file_path.ends_with("/carl.glb"),"named resident has actual Carl species rig: "+n.char_name):return
  if not require(n.model.find_children("*","Skeleton3D",true,false).size()>0 and n.anim!=null and n.anim.has_animation("walk") and n.is_on_floor(),"native rig/walk/floor "+n.char_name):return
  if not require(n.routine.size()>=2 and n.collision_layer==0 and (n.collision_mask&1)==1,"resident has safe routine and solid-world capsule, not a player blocker "+n.char_name):return
  var material:Material=null
  for mesh:MeshInstance3D in n.model.find_children("*","MeshInstance3D",true,false):
   if mesh.mesh!=null and mesh.mesh.get_surface_count()>0:material=mesh.get_active_material(0);break
  if not require(material is ShaderMaterial and material.resource_name.begins_with("WindBellCowLook"),"individual cow art is fitted without replacing source rig "+n.char_name):return
  if not require(n.model.has_meta("windbell_job_wear") and n.model.find_child("WindBellJobWear",true,false) is BoneAttachment3D,"job-specific removable gear follows actual chest rig "+n.char_name):return
  names.append(n.char_name)
  look_ids.append(n.model.get_meta("windbell_cow_look"))
  tasks.append(n.extra.windbell_job)
  start_positions.append(n.global_position);travelled.append(0.);grounded.append(0);walked.append(0)
 if not require(names.size()==10 and names.all(func(s):return names.count(s)==1) and look_ids.all(func(i):return look_ids.count(i)==1) and originals.all(func(s):return names.has(s)),"ten distinct identities/looks; original four names retained"):return
 if not require(tasks.any(func(s):return s.contains("farmer")) and tasks.any(func(s):return s.contains("miller")) and tasks.any(func(s):return s.contains("trader")),"farms, mills and actual trader routines represented"):return
 var carl:Node=game.folk.by_name.get("Carl")
 if not require(carl!=null and carl.role=="carl" and not carl.model.has_meta("windbell_cow_look"),"unique named Carl and his quest/actor remains untouched"):return
 var poses:Array=[game.player(1).pet,game.player(2).pet]
 var route:Array[Vector3]=[]
 for p:Vector3 in fort.TRAIL:route.append(Vector3(p.x,p.z,p.y))
 # From the original road, through the open gate, to the public viewing
 # space immediately by the working mill/bell courtyard.
 # Keep the checkpoint bowl solid; the through-path goes around its west
 # side rather than treating a save point as an invisible walk-through.
 route.append(CENTER+Vector3(-2.3,0,2.25))
 route.append(CENTER+Vector3(-2.25,0,-1.35))
 route.append(CENTER+Vector3(-.4,0,-2.0))
 var fire:Node=game.find_child("WindBellFortressFire",true,false)
 if not require(is_instance_valid(fire) and fire.seat_pads.size()==5 and fire.hitbox.collision_layer==(1<<22),"original checkpoint retains solid contact and five spawn pads"):return
 var axis:=Vector3(.92,0,.39).normalized()
 place(poses[0],route[0]+axis*.63)
 place(poses[1],route[0]-axis*.63)
 for i in 20:await step()
 var wheel_start:Basis=fort._wheel.basis
 for i in range(1,route.size()):
  var heading:=route[i]-route[i-1];heading.y=0
  axis=Vector3(-heading.z,0,heading.x).normalized()
  if not await walk_pair(poses,route[i],axis,"outgoing hoofway point %d"%i):return
 if not require(poses.all(func(p):return p.global_position.distance_to(CENTER+Vector3(5.55,0,-4.16))<8.),"both players reached the actual windmill courtyard"):return
 # Pause a few ticks to let every character settle before returning.
 for i in 24:await step()
 for i in range(route.size()-2,-1,-1):
  var heading:=route[i+1]-route[i];heading.y=0
  axis=Vector3(-heading.z,0,heading.x).normalized()
  if not await walk_pair(poses,route[i],axis,"return hoofway point %d"%i):return
 if not require(not wheel_start.is_equal_approx(fort._wheel.basis) and is_instance_valid(fort._bell_reach) and fort._bell_reach.monitoring,"windmill remains animated; bell sensor unchanged"):return
 # Allow slow traders to finish calls and walk to the next safe stop.
 for i in 120:await step()
 for i in herd.size():
  if not require(travelled[i]>.65 and walked[i]>0 and grounded[i]>=samples*.92,
   "%s actual rounds: %.2fm travel, %d animated walk / %d samples, %d grounded"%[herd[i].char_name,travelled[i],walked[i],samples,grounded[i]]):return
 print("WINDBELL COW FOLK LIVE PASS; ten unique cow folk, both complete walking round trip, all NPCs walk on real terrain")
 game.queue_free();await process_frame;quit()
