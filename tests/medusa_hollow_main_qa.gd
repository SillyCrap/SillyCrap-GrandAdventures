extends SceneTree
## Actual Main with two real controllable local heroes. Start on the existing
## Jade pass and walk into the hidden retreat and back without jumping.
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_y(xz:Vector2,guess:float)->float:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 8:
  var ray:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,guess+3.,xz.y),Vector3(xz.x,guess-4.,xz.y),1,exclude)
  var hit:=space.intersect_ray(ray)
  if hit.is_empty():return INF
  if hit.collider is StaticBody3D:return hit.position.y
  exclude.append(hit.collider.get_rid())
 return INF
func walk(p:CharacterBody3D,goal:Vector3)->bool:
 var best:=INF;var last:=0
 var prev:=p.global_position
 for tick in 520:
  var delta:Vector3=(goal-p.global_position).slide(Vector3.UP)
  if delta.length()<.42 and absf(p.global_position.y-goal.y)<.95:
   p.forced={"move":Vector3.ZERO}
   print("HOLLOW WALK ",p.char_name," ",p.global_position)
   return true
  p.forced={"move":delta.normalized()}
  await physics_frame
  if p.global_position.distance_to(prev)>1.7 or p.has_meta("passing"):
   printerr("HOLLOW unintended teleport ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.025:best=delta.length();last=tick
  if tick-last>160:break
 var contacts:Array=[]
 for i in p.get_slide_collision_count():contacts.append(str(p.get_slide_collision(i).get_collider().get_path()))
 printerr("HOLLOW STALL ",p.char_name," ",p.global_position," goal ",goal," ",contacts)
 return false
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for id in game.story.checkpoint_bear.required_ids():game.story.checkpoint_bear.receipts[id]=true      # (or the Bear drops in at her fire, and stands in the way)
 for i in 38:await physics_frame
 var hollow=game.level.hollow
 var terrain=game.level.terrain
 space=game.level.get_world_3d().direct_space_state
 pets=[game.player(1).pet,game.player(2).pet]
 if "--sample" in OS.get_cmdline_user_args():
  var file:=FileAccess.open("/tmp/medusa-hollow-native-terrain.bin",FileAccess.WRITE)
  file.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":terrain.visual_surface_vertices()})
  file.close()
  print("HOLLOW actual terrain exported for cropped render")
 if "--sample-only" in OS.get_cmdline_user_args():
  game.queue_free();await process_frame;quit(0);return
 var med=game.folk.by_name.get("Medusa")
 var fire=game.level.get_node_or_null("MedusaHollowFire")
 if not is_instance_valid(med) or med.home.distance_to(hollow.home)>.03 or fire==null or fire.seat_pads.size()!=5:
  printerr("HOLLOW missing Medusa home or five seats");quit(2);return
 print("HOLLOW MEDUSA home=",med.home," fire=",fire.global_position," pads=",fire.seat_pads)
 if "--petrified" in OS.get_cmdline_user_args():
  var kinds:Array=[]
  for statue in hollow.statues:
   if not statue.get_meta("petrified_ready",false):
    printerr("HOLLOW baked guest missing ",statue.name);quit(5);return
   var shell:Node3D=statue.get_node("StaticPetrifiedGuest")
   var bounds:AABB=shell.get_meta("fitted_bounds")
   if absf(bounds.position.y-.18)>.006 or shell.get_meta("baked_vertices",0)<1000 or shell.get_meta("pose_delta",0.)<.02 or not statue.find_children("*","Skeleton3D",true,false).is_empty():
    printerr("HOLLOW baked geometry invalid ",statue.name," ",bounds);quit(5);return
   for item:MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
    for surface in item.mesh.get_surface_count():
     if item.mesh.surface_get_arrays(surface)[Mesh.ARRAY_BONES]!=null or item.material_override==null:
      printerr("HOLLOW figure still skinned or untextured");quit(5);return
   var figure_foot:float=statue.position.y-float(statue.get_meta("support_depth",0.))
   var hull:MeshInstance3D=statue.get_child(0)
   var radius:float=hull.mesh.bottom_radius
   var verts:PackedVector3Array=terrain.visual_surface_vertices()
   var worst:=0.
   for i in 12:
    var u:=Vector2.from_angle(float(i)*TAU/12.)*radius
    var floor_at:float=terrain.visual_surface_y(statue.position.x+u.x,statue.position.z+u.y,verts)
    worst=maxf(worst,figure_foot-floor_at)
   if worst>.002:printerr("HOLLOW floating pedestal ",statue.name," ",worst);quit(5);return
   print("HOLLOW ROOT ",statue.name," depth ",statue.get_meta("support_depth")," max gap ",worst)
   kinds.append(shell.get_meta("frozen_kind"))
   print("HOLLOW STATIC ",statue.name," ",shell.get_meta("pose_clip")," ",shell.get_meta("baked_vertices")," vertices pose delta ",shell.get_meta("pose_delta")," fit ",bounds)
  if kinds.size()!=3 or not kinds.has("rat") or not kinds.has("ram") or not kinds.has("cat_frantic") or hollow.get_node_or_null("DivinerOfferingBench")==null:
   printerr("HOLLOW missing authored animals or offering bench");quit(5);return
  var brew:MeshInstance3D=hollow.get_node("FittedCauldronBrew")
  var pot:Node3D=hollow.get_node("Kit_cook_pot")
  var local:Vector3=pot.transform.affine_inverse()*brew.position
  if local.y+brew.mesh.height*.5>=.525 or brew.mesh.top_radius>.24 or absf(local.x-.04)>.005:
   printerr("HOLLOW brew above rim or oversized ",local," ",brew.mesh.top_radius);quit(5);return
  print("HOLLOW fitted brew ",local," radius ",brew.mesh.top_radius," surface top ",local.y+brew.mesh.height*.5)


 var tarot_trial:bool="--tarot" in OS.get_cmdline_user_args()
 var state=root.get_node("Game")
 if tarot_trial:
  for slot in [1,2]:
   var chain=state.tarot_progression
   if not (chain.find_first(slot,"rider_waite",state) and chain.activate(slot,1,"rider_waite",state) and chain.start_encounter(slot,1,"rider_waite",state) and chain.encounter_defeated(slot,1) and chain.seal(slot,1,state)):
    printerr("HOLLOW Tarot scenario could not set up genuine earned key");quit(6);return
   state.add_gold(6,slot)
 var other_pets:Array=pets.duplicate()
 var route:Array[Vector3]=[Vector3(-61,-17.6,-18),Vector3(-58,-16.2,-21),Vector3(-54,-14.2,-26),Vector3(-50,-12,-28.8),Vector3(-48.7,-12,-30.8),Vector3(-48.0,-12,-32.1)]
 for n in pets.size():
  var p:CharacterBody3D=pets[n];var other:CharacterBody3D=other_pets[1-n]
  other.frozen=true;other.global_position=Vector3(0,3,0)
  # Clear an incidental spawn-side ragdoll before the single allowed
  # staging move. This is not used once the real route walk begins.
  p.frozen=true
  if p.rig:p.rig.stop_now()
  var from:=route[0]
  from.y=floor_y(Vector2(from.x,from.z),from.y)
  if not is_finite(from.y):printerr("HOLLOW start floor absent");quit(3);return
  p.global_position=from+Vector3.UP*.16;p.velocity=Vector3.ZERO;p._unassisted_drop_start=INF;p.forced={"move":Vector3.ZERO}
  p.frozen=false
  for i in 12:await physics_frame
  if p.global_position.distance_to(from)>1.2:
   printerr("HOLLOW failed initial staging ",p.char_name," ",p.global_position," wanted ",from);quit(3);return
  respawns[p]=0
  p.respawned.connect(func():respawns[p]+=1)
  var points:Array=route.duplicate();var back:Array=route.duplicate();back.reverse();points.append_array(back.slice(1))
  for idx in points.size():
   var target:Vector3=points[idx]
   var at:=target
   at.y=floor_y(Vector2(target.x,target.z),target.y)
   if not is_finite(at.y) or not await walk(p,at) or respawns[p]!=0:
    printerr("HOLLOW route failed or respawned ",p.char_name," ",respawns[p]);quit(4);return
   if tarot_trial and idx==route.size()-1:
    var slot:int=n+1
    var before_gold:int=state.gold_for(slot)
    var before_other:Dictionary=state.tarot_progression.state(2 if slot==1 else 1)
    if state.tarot_progression.state(slot).phase!="found":
     printerr("HOLLOW premature activation");quit(6);return
    p.forced={"move":Vector3.ZERO,"interact":true}
    for i in 20:await physics_frame
    if state.tarot_progression.state(slot).phase!="found" or state.gold_for(slot)!=before_gold or state.tarot_progression.state(2 if slot==1 else 1)!=before_other:
     printerr("HOLLOW physical held Tarot handoff failed ",p.char_name," distance=",p.global_position.distance_to(med.global_position)," state=",state.tarot_progression.state(slot));quit(6);return
    print("HOLLOW PASS real held Tarot handoff via Pet input ",p.char_name," at ",p.global_position)
  print("HOLLOW PASS ",p.char_name," walked Jade pass to Medusa and back")
  p.forced={"move":Vector3.ZERO}
 game.queue_free();await process_frame;quit(0)
