extends SceneTree
## Real assembled Main, original Lantern Town-to-Jade trail and both
## controllable heroes out and back, no jump or checkpoint shortcuts.
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 12:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*3.,p-Vector3.UP*4.,1,exclude)
  var h:=space.intersect_ray(ray)
  if h.is_empty():return Vector3.INF
  if h.collider is StaticBody3D:return h.position
  exclude.append(h.collider.get_rid())
 return Vector3.INF
func walk(p:CharacterBody3D,dest:Vector3,index:int)->bool:
 var last:=0;var best:=INF;var prev:=p.global_position;var round_them:=0
 for frame in 430:
  var delta:Vector3=(dest-p.global_position).slide(Vector3.UP)
  if delta.length()<.45 and absf(p.global_position.y-dest.y)<1.1:
   p.forced={"move":Vector3.ZERO};return true
  # Somebody standing in the lane isn't the land's fault: go round them, as a player would.
  for j in p.get_slide_collision_count():
   var who=p.get_slide_collision(j).get_collider()
   if who.is_in_group("folk"):
    if round_them<=0:print("WEST going round ",who.name," ",who.global_position," at ",p.global_position)
    round_them=40
  round_them-=1
  p.forced={"move":delta.normalized().rotated(Vector3.UP,1.15 if round_them>0 else 0.)}
  await physics_frame
  if p.global_position.distance_to(prev)>2.1 or respawns[p]!=0 or p.has_meta("passing"):
   printerr("WEST unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.028:best=delta.length();last=frame
  if frame-last>150:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var hit:=p.get_slide_collision(j)
  hits.append([str(hit.get_collider().get_path()),hit.get_normal(),hit.get_position(),hit.get_travel(),hit.get_remainder()])
 print("WEST STALL STATE velocity ",p.velocity," floor ",p.is_on_floor()," wall ",p.is_on_wall()," frozen ",p.frozen," actual motion ",p.get_position_delta()," forced ",p.forced)
 printerr("WEST STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for i in 35:await physics_frame
 game.story.checkpoint_bear.receipts["west_pass"]=true   # (his kettle fight is won already: this is about the road, not the Bear)
 var v=game.level.valley;var terrain=game.level.terrain
 pets=[game.player(1).pet,game.player(2).pet]
 space=root.world_3d.direct_space_state
 if "--sample" in OS.get_cmdline_user_args():
  var file:=FileAccess.open("/tmp/west-pass-native-terrain.bin",FileAccess.WRITE)
  file.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":terrain.visual_surface_vertices()})
  file.close()
 var points:Array[Vector3]=[]
 var public_route:Array=v.public_trail()
 for i in public_route.size()-1:
  var a:Vector3=public_route[i];var b:Vector3=public_route[i+1]
  var n:=ceili(Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))/2.)
  for j in n:
   var q:=a.lerp(b,float(j)/n)
   var p:=floor_at(Vector3(q.x,q.z,q.y))
   if not p.is_finite():printerr("WEST missing floor ",q);quit(2);return
   points.append(p)
 var last:Vector3=public_route[-1]
 points.append(floor_at(Vector3(last.x,last.z,last.y)))
 for i in range(1,points.size()):
  if absf(points[i].y-points[i-1].y)>3.:
   printerr("WEST large floor step ",i," ",points[i-1]," ",points[i]);quit(2);return
 if "--alley-only" in OS.get_cmdline_user_args():points=points.slice(0,14)
 if "--seam-probe" in OS.get_cmdline_user_args():
  points=points.slice(2,10);points.reverse()
 print("WEST native ",points.size()," sampled trail points, start ",points[0]," end ",points[-1])
 var fire=game.level.get_node_or_null("WestPassTurnoutFire")
 if not is_instance_valid(fire) or fire.seat_pads.size()!=5:
  printerr("WEST missing five-seat turnout fire");quit(2);return
 print("WEST existing turnout fire ",fire.global_position," seats ",fire.seat_pads.size())
 for k in ([1] if "--larry" in OS.get_cmdline_user_args() else [0] if "--stiffles" in OS.get_cmdline_user_args() else [0,1]):
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(0,3,0)
  p.frozen=true
  if p.rig:p.rig.stop_now()
  p.global_position=points[0]+Vector3.UP*.16;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO}
  p.frozen=false
  for f in 10:await physics_frame
  if p.global_position.distance_to(points[0])>1.2:
   printerr("WEST initial stage invalid ",p.char_name);quit(3);return
  respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
  for i in points.size():
   if not await walk(p,points[i],i):quit(4);return
   if i%8==0:print("WEST point ",p.char_name," ",i," ",p.global_position)
  print("WEST ",p.char_name," passed plaza seam" if "--alley-only" in OS.get_cmdline_user_args() or "--seam-probe" in OS.get_cmdline_user_args() else " passed Lantern Town to Jade gate")
  for i in range(points.size()-2,-1,-1):
   if not await walk(p,points[i],i):quit(4);return
   if i%8==0:print("WEST return ",p.char_name," ",i," ",p.global_position)
  if respawns[p]!=0:quit(4);return
  print("WEST PASS ",p.char_name," out and back, no jump or respawn")
 if "--alley-only" not in OS.get_cmdline_user_args() and "--seam-probe" not in OS.get_cmdline_user_args() and not game.exploration_map.to_save().has("west_pass"):
  printerr("WEST actual map pin not discovered");quit(5);return
 if "--alley-only" not in OS.get_cmdline_user_args() and "--seam-probe" not in OS.get_cmdline_user_args():print("WEST map discovered via physical walk")
 game.queue_free();await process_frame;quit()
