extends SceneTree
## Real assembled Main, two local heroes on the two bridge approaches.
## Measure live bone pose changes on every vendor, shopper and courier while
## both heroes walk the market, rather than just checking animation names or
## transformed root positions.
const M:=preload("res://scripts/high_lake_market_plan.gd")
const LAND:=preload("res://scripts/high_lake_landform.gd")
var game
var traffic
var shoppers:Array=[]
var sellers:Array=[]
var ticks:=0
var misses:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 print("LIVE MARKET ", "PASS " if ok else "FAIL ",label)
 if not ok:misses+=1
func capture(n:Node,ap:AnimationPlayer)->Dictionary:
 var bones=n.find_children("*","Skeleton3D",true,false)
 if bones.is_empty():return {}
 var sk:Skeleton3D=bones[0]
 var legs:Array=[]
 for j in sk.get_bone_count():
  if String(sk.get_bone_name(j)).begins_with("thigh.") or String(sk.get_bone_name(j)).begins_with("shin."):legs.append(j)
 return {"n":n,"sk":sk,"ap":ap,"old":pose(sk),"legs":legs,"moves":0,"late":0,"gestures":0,"first":n.global_position,"distance":0.,"near":0}
func pose(sk:Skeleton3D)->Array:
 var rotations:Array=[]
 for i in sk.get_bone_count():rotations.append(sk.get_bone_pose_rotation(i))
 return rotations
func delta(a:Array,b:Array,indices:=[])->float:
 var result:=0.
 for i in (range(a.size()) if indices.is_empty() else indices):result=maxf(result,a[i].angle_to(b[i]))
 return result
func observe()->void:
 for d in shoppers+sellers:
  var ap:AnimationPlayer=d.ap;var n:Node3D=d.n
  if not is_instance_valid(ap) or not n.visible:continue
  var newer:=pose(d.sk)
  var near:bool=game.all_pets().any(func(p):return p.global_position.distance_to(n.global_position)<30.)
  if near:
   d.near+=1
   if ap.current_animation in ["walk","run"] and delta(d.old,newer,d.legs)>.025:
    d.moves+=1
    if d.near>22:d.late+=1
   if ap.current_animation in ["crouch","fidget","act"] and delta(d.old,newer)>.025:
    d.gestures+=1
   d.distance=maxf(d.distance,n.global_position.distance_to(d.first))
  d.old=newer
func step()->void:
 await physics_frame
 ticks+=1
 if ticks%9==0:
  if shoppers.size()<12:
   for i in range(traffic.ASSETS.size(),traffic._actors.size()):
    var actor=traffic._actors[i]
    if traffic._clips[i] and not shoppers.any(func(d):return d.n==actor):
     var record:=capture(actor,traffic._clips[i])
     if not record.is_empty():shoppers.append(record)
  observe()
func place(p:CharacterBody3D,at:Vector3,space:PhysicsDirectSpaceState3D)->void:
 var support=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.23,at-Vector3.UP*1.15,1))
 p.global_position=support.position+Vector3.UP*.10 if not support.is_empty() else at+Vector3.UP*.10
 p.velocity=Vector3.ZERO
 p._unassisted_drop_start=INF
 p.forced={"move":Vector3.ZERO}
func walk_pair(heroes:Array,paths:Array)->bool:
 var ids:=[0,0]
 var best:=[INF,INF]
 var stalled:=[0,0]
 for f in 5600:
  await step()
  for i in 2:
   var p=heroes[i]
   if ids[i]>=paths[i].size():continue
   var at:Vector3=paths[i][ids[i]]
   var diff:Vector3=(at-p.global_position).slide(Vector3.UP)
   if diff.length()<.76 and absf(p.global_position.y-at.y)<.57:
    ids[i]+=1;best[i]=INF;stalled[i]=f
    if ids[i]>=paths[i].size():p.forced={"move":Vector3.ZERO}
    continue
   p.forced={"move":diff.normalized()}
   if diff.length()<best[i]-.02:
    best[i]=diff.length();stalled[i]=f
   if f-stalled[i]>150:
    var hits:Array=[]
    for j in p.get_slide_collision_count():hits.append(str(p.get_slide_collision(j).get_collider().get_path()))
    print("LIVE MARKET STALL P",i+1," at ",p.global_position," toward ",at," hits ",hits)
    return false
  if ids[0]>=paths[0].size() and ids[1]>=paths[1].size():
   for i in 8:await step()
   return heroes[0].is_on_floor() and heroes[1].is_on_floor()
 return false
func run()->void:
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 30:await physics_frame
 var heroes:Array=[game.player(1).pet,game.player(2).pet]
 traffic=game.find_child("HighLakeMarketAndShoreResidents",true,false)
 check(is_instance_valid(traffic),"real market crowd present")
 if not is_instance_valid(traffic):quit(1);return
 for spec in M.VENDORS:
  if M.RELOCATED.has(spec[0]):continue # regional routines exercised by shop distribution QA
  var n=game.folk.by_name.get(spec[0])
  check(is_instance_valid(n) and n.anim!=null and n.collision_layer==0,"rigged nonblocking merchant "+String(spec[0]))
  if is_instance_valid(n) and n.anim!=null:
   var record:=capture(n,n.anim)
   if not record.is_empty():sellers.append(record)
 var paths:Array=[];var starts:Array=[]
 var space:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
 for north:bool in [false,true]:
  var end:Vector3=LAND.BRIDGE_NORTH if north else LAND.BRIDGE_SOUTH
  var z:=end.z+(2.4 if north else -2.4)
  var start:=Vector3(LAND.bridge_center_x(z),M.DECK_Y,z)
  starts.append(start)
  place(heroes[starts.size()-1],start,space)
  var route:Array=(M.NORTH_JOIN[0] if north else M.SOUTH_JOIN[1]).duplicate()
  var street:Array=M.sidewalk(4 if north else 0)
  if not north:street.reverse()
  for k in range(3,street.size(),3):route.append(street[k])
  if route.back()!=street.back():route.append(street.back())
  paths.append(route)
 for i in 20:await step()
 check(await walk_pair(heroes,paths),"both actual local heroes walked bridge to far market shops, no jumping")
 # Let the far-end vendors get an entire work cycle with the heroes nearby.
 for i in 420:await step()
 for i in 2:
  paths[i].reverse();paths[i].append(starts[i])
 check(await walk_pair(heroes,paths),"both local heroes returned to bridge through the active crowd")
 check(shoppers.size()==12,"all twelve scenic adult walkers/couriers appeared naturally")
 for d in shoppers:
  var ok:bool=d.moves>=6 and d.late>=4 and d.gestures>=2 and d.distance>1.
  check(ok,"%s genuine moving leg poses=%d late=%d fidget poses=%d distance=%.2f"%( [d.n.name,d.moves,d.late,d.gestures,d.distance]))
 check(sellers.size()==M.VENDORS.size()-M.RELOCATED.size(),"all retained High Lake merchants have original work loops")
 for d in sellers:
  var count:int=d.n.extra.get("market_work_count",0)
  check(d.gestures>=3 and count>=1 and d.near>10 and d.n.is_on_floor(),"%s actual work poses=%d rounds=%d nearby=%d grounded=%s"%[d.n.char_name,d.gestures,count,d.near,d.n.is_on_floor()])
 print("MARKET LIVE failures=",misses)
 game.queue_free();await process_frame
 quit(1 if misses else 0)
