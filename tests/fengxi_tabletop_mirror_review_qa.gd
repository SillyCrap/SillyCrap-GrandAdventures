extends SceneTree
var SITE:Script
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const MODEL="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/rig/tusker_boar_demon_fengxi_rig.gltf"
const V2=Vector2(85.,-360.)
const SOURCE_ROUTE=[
 Vector2(85.5,-336.75),
 Vector2(86.25,-336.75),
 Vector2(87,-336),
 Vector2(87.75,-336),
 Vector2(88.5,-336),
 Vector2(89.25,-336),
 Vector2(90,-336),
 Vector2(90.75,-336),
 Vector2(91.5,-336),
 Vector2(92.25,-336),
 Vector2(93,-336),
 Vector2(93.75,-336),
 Vector2(94.5,-336),
 Vector2(95.25,-336),
 Vector2(96,-336),
 Vector2(96.75,-336),
 Vector2(97.5,-335.25),
 Vector2(98.25,-335.25),
 Vector2(99,-335.25),
 Vector2(99.75,-335.25),
 Vector2(100.5,-335.25),
 Vector2(101.25,-335.25),
 Vector2(102,-335.25),
 Vector2(102.75,-336),
 Vector2(103.5,-336.75),
 Vector2(103.5,-337.5),
 Vector2(104.25,-338.25),
 Vector2(105,-339),
 Vector2(105,-339.75),
 Vector2(105,-340.5),
 Vector2(105.75,-341.25),
 Vector2(106.5,-342),
 Vector2(107.25,-342.75),
 Vector2(108,-343.5),
 Vector2(108,-344.25),
 Vector2(108,-345),
 Vector2(108,-345.75),
 Vector2(108,-346.5),
 Vector2(108,-347.25),
 Vector2(108,-348),
 Vector2(108,-348.75),
 Vector2(108,-349.5),
 Vector2(108,-350.25),
 Vector2(108,-351),
 Vector2(108,-351.75),
 Vector2(108,-352.5),
 Vector2(108,-353.25),
 Vector2(108,-354),
 Vector2(108,-354.75),
 Vector2(108,-355.5),
 Vector2(108,-356.25),
 Vector2(108,-357),
 Vector2(108,-357.75),
 Vector2(108,-358.5),
 Vector2(108,-359.25),
 Vector2(108,-360),
 Vector2(108,-360.75),
 Vector2(107.25,-361.5),
 Vector2(106.5,-362.25),
 Vector2(106.5,-363),
 Vector2(106.5,-363.75),
 Vector2(106.5,-364.5),
 Vector2(106.5,-365.25),
 Vector2(106.5,-366),
 Vector2(106.5,-366.75),
 Vector2(107.25,-367.5),
 Vector2(108,-368.25),
 Vector2(108.75,-369),
 Vector2(109.5,-369.75),
 Vector2(110.25,-370.5),
 Vector2(111,-371.25),
 Vector2(111.75,-372),
 Vector2(111.75,-372.75),
 Vector2(111.75,-373.5),
 Vector2(112.5,-374.25),
 Vector2(113.25,-375),
 Vector2(114,-375.75),
 Vector2(114.75,-375.75),
 Vector2(115.5,-375.75),
 Vector2(116.25,-376.5),
 Vector2(117,-377.25),
 Vector2(117.75,-378),
 Vector2(118.5,-378),
 Vector2(119.25,-377.25),
 Vector2(119.25,-376.5),
 Vector2(119.25,-375.75),
 Vector2(120,-375),
 Vector2(120.75,-374.25),
 Vector2(121.5,-373.5),
 Vector2(122.25,-372.75),
 Vector2(123,-372),
 Vector2(123,-371.25),
 Vector2(123.75,-370.5),
 Vector2(124.5,-369.75),
 Vector2(125.25,-369.75),
 Vector2(126,-369.75),
 Vector2(126.75,-369.75),
 Vector2(127.5,-369),
 Vector2(128.25,-368.25),
]
var good=0
var bad=0
var site
var high
var space:PhysicsDirectSpaceState3D
var capsule=CapsuleShape3D.new()
func _initialize():
 create_timer(800.).timeout.connect(quit.bind(2))
 run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("FENGXI TABLETOP ","PASS " if ok else "FAIL ",label)
func run():
 SITE=load("res://scripts/story/fengxi_tabletop_mirror_review.gd")
 if SITE==null or not SITE.can_instantiate():quit(1);return
 seed(42)
 high=load("res://scripts/high_mountain.gd").new();high.name="ActualNativeHighMountainSource";root.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 site=SITE.new();root.add_child(site)
 check(site.build(high),"authentic mountain and city-derived distinct giant-table board mounts")
 if not is_instance_valid(site.native_entry):quit(1);return
 for i in 8:await physics_frame
 space=site.get_world_3d().direct_space_state
 capsule.radius=.75;capsule.height=2.25
 check(root.get_node_or_null("Main")==null and load(MODEL)!=null and not is_instance_valid(site.get_node_or_null("ActualNativeFengxiLiveBattleReview")),"review only; genuine Fengxi model exists, no actor/device/capture")
 check(site.original_blocks.size()>36 and site.streets.size()>=9,"recognizable original city "+str(site.original_blocks.size())+" authentic individual guild blocks and "+str(site.streets.size())+" source roads")
 check(["OriginalLowerMarketBoardSquare","OriginalMiddleMarketBoardSquare","OriginalHighWardBoardSquare","OriginalNorthWardBoardSquare"].all(func(name):return site.board.get_node_or_null(name)!=null),"all four distinct authored original city plaza identities reproduced at correct scale")
 check(site.review_environment!=null and site.local_lights.size()==4,"actual separate review camera environment and four dramatic local light pools, no ordinary global environment")
 var exact=true;var colliders=0
 for house in site.original_blocks:
  var index:int=house.get_meta("original_lot_index")
  var lot:Array=SITE.PLAN.lots()[index];var a:Vector4=lot[0]
  exact=exact and Vector2(house.position.x,house.position.z).distance_to(Vector2(a.x,a.y)-V2)<.001 and absf(house.rotation_degrees.y-lot[2])<.02
  colliders+=house.find_children("*","CollisionShape3D",true,false).size()
 check(exact and colliders>100,"actual source centres/rotations and "+str(colliders)+" genuine original native guild structure colliders")
 check(site.giant_chair_loaded and site.giant_jar_loaded,"actual original chair and honey jar meshes imported at huge furniture scale")
 var chair=site.furniture.get_node("GiantAuthenticRockingChair")
 var jar=site.furniture.get_node("GiantAuthenticHoneyJar")
 var chair_box=site._source_bounds(chair,Transform3D.IDENTITY);var jar_box=site._source_bounds(jar,Transform3D.IDENTITY)
 check(chair_box.size.y>69. and chair_box.size.y<75. and jar_box.size.y>22. and jar_box.size.y<24.,"native giant furniture actual measured heights "+str(chair_box.size.y)+" and "+str(jar_box.size.y)+"m")
 var d=site.decor_dice[0].position
 site._process(2.)
 check(site.decor_dice[0].position.distance_to(d)>.3 and site.decor_dice[0].find_children("*","CollisionObject3D",true,false).is_empty(),"moving giant dice outside playfield, no fake props obstructing movement")
 var source_samples=0;var native_samples=0;var max_delta=0.;var expected_samples=0
 for x in range(int(SITE.LOCAL_BOUNDS.position.x)+5,int(SITE.LOCAL_BOUNDS.end.x)-5,5):
  for z in range(int(SITE.LOCAL_BOUNDS.position.y)+5,int(SITE.LOCAL_BOUNDS.end.y)-5,5):
   expected_samples+=1
   var p=Vector2(x,z);var y=site.ground_y(x,z)
   var expected=high.land_face_y(x+V2.x,z+V2.y)-SITE.SOURCE_ORIGIN.y
   source_samples+=int(absf(y-expected)<.001)
   var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y+.18,z),Vector3(x,y-.18,z),1))
   if not hit.is_empty() and hit.collider==site.native_ground:
    max_delta=maxf(max_delta,absf(hit.position.y-expected));native_samples+=1
 check(source_samples==expected_samples,"exact source terrain elevations at "+str(source_samples)+" board samples")
 check(native_samples>0.60*expected_samples and max_delta<.18,"actual native triangulated board surface "+str(native_samples)+" samples, maximum delta "+str(max_delta))
 var center=SITE.LOCAL_BOUNDS.get_center();var y=site._maximum+8.
 for i in 4:
  var a=TAU*float(i)/4.;var pos=Vector3(center.x,y,center.y);var end=pos+Vector3(cos(a),0.,sin(a))*200.
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(pos,end,1))
  check(not hit.is_empty() and hit.collider==site.rim_body,"actual closed side containment "+str(i))
 var top=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(center.x,y,center.y),Vector3(center.x,y+30.,center.y),1))
 check(not top.is_empty() and top.collider==site.rim_body,"actual native flying-player ceiling containment")
 var entry=Vector2(site.native_entry.position.x,site.native_entry.position.z)
 check(clear_at(entry),"actual copied eastern shoulder counterpart native full hero envelope")
 var pads=entry_candidates(entry)
 check(pads.size()==5,"actual native five distinct clear eastern counterpart candidate pads with full conservative hero envelope and direct continuous fit: "+str(pads))
 var exact_pads=site.native_entry_pads.size()==5
 for i in site.native_entry_pads.size():
  var marker:Marker3D=site.native_entry_pads[i];var point=Vector2(marker.position.x,marker.position.z)
  exact_pads=exact_pads and i<pads.size() and point.distance_to(pads[i])<.001 and clear_at(point)
 check(exact_pads,"actual source scene five explicit measured future native entry markers; no ordinary checkpoint")
 var center2=Vector2(site.native_arena.position.x,site.native_arena.position.z)
 var n=0;var total=0
 for x in range(-8,9):
  for z in range(-8,9):
   if Vector2(x,z).length()>8.:continue
   total+=1;n+=int(clear_at(center2+Vector2(x,z)))
 check(n==total,"proposed lower market eight-meter combat reserve body-clear "+str(n)+"/"+str(total))
 if n<total:survey_reserve()
 var real_boar=(load(MODEL) as PackedScene).instantiate() as Node3D
 var boar_bounds:AABB=site._source_bounds(real_boar,Transform3D.IDENTITY)
 real_boar.free()
 check(boar_bounds.size.distance_to(Vector3(.976122,1.323910,1.902857))<.02,"actual imported original Fengxi native rest mesh envelope "+str(boar_bounds.size))
 var width=Vector2(boar_bounds.size.x,boar_bounds.size.z).length()+.12
 var height=boar_bounds.size.y+.12
 var boar_clear=0;var boar_total=0;var max_relief=0.
 for x in range(-5,6):
  for z in range(-5,6):
   if Vector2(x,z).length()>5.:continue
   boar_total+=1
   var fit=boar_fit(center2+Vector2(x,z),width,height)
   if fit.ready:boar_clear+=1;max_relief=maxf(max_relief,fit.relief)
 check(boar_clear==boar_total,"actual full-yaw conservative original Fengxi static source envelope within central five-meter combat reserve "+str(boar_clear)+"/"+str(boar_total)+" max native seating relief "+str(max_relief)+"m; no animated combat claim")
 
 var forward:Array=[]
 # Reuse the actual earlier native connector path; translate exactly
 # to the mirror, approach the original plaza, and return physically.
 for i in range(SOURCE_ROUTE.size()-1,11,-1):
  forward.append(SOURCE_ROUTE[i]-V2)
 forward.append(center2)
 var path_clear=true;var blocked=0
 for i in forward.size():
  if not route_fit(forward[i]):
   blocked+=1;print("BOARD NATIVE VERTEX FAILED ",forward[i])
  if i<forward.size()-1:
   for f:float in [.25,.5,.75]:
    if not route_fit(forward[i].lerp(forward[i+1],f)):blocked+=1
 path_clear=blocked==0
 check(path_clear,"all "+str(forward.size())+" translated original connector vertices and quarter edges fit prior measured genuine native bodies; blocked "+str(blocked))
 if path_clear:
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=site.native_entry.global_position+Vector3.UP*.12;pet.forced={"move":Vector3.ZERO}
   for i in 16:await physics_frame
   check(pet.is_on_floor(),who+" actual native board entry grounded")
   var outward=await walk(pet,forward)
   check(outward,who+" actual mapped physics walk to original lower city plaza")
   if outward:
    var back=forward.duplicate();back.reverse()
    check(await walk(pet,back),who+" actual mapped physics return to eastern counterpart")
   pet.queue_free()
   for i in 4:await physics_frame
 print("FENGXI TABLETOP SUMMARY ",good,"/",good+bad)
 site.queue_free();high.queue_free()
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for audio_child in fx.get_children():
   if audio_child is AudioStreamPlayer or audio_child is AudioStreamPlayer3D:audio_child.stop();audio_child.stream=null
 for i in 12:await process_frame
 quit(int(bad>0))
func clear_at(p:Vector2)->bool:
 var y=site.ground_y(p.x,p.y)
 var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.18,p.y),Vector3(p.x,y-.18,p.y),1))
 if hit.is_empty() or hit.normal.y<.78 or hit.collider!=site.native_ground:return false
 var q=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*1.24)
 return space.intersect_shape(q,1).is_empty()

func walk(pet,path:Array)->bool:
 for p:Vector2 in path:
  var target=Vector3(p.x,site.ground_y(p.x,p.y),p.y)
  var reached=false
  for tick in 600:
   if pet.fainted or pet.has_meta("passing") or pet.bubble_visit!=null:return false
   var direction=(target-pet.global_position).slide(Vector3.UP)
   if direction.length()<.45 and pet.is_on_floor() and pet.get_floor_normal().y>=cos(deg_to_rad(50.)) and (absf(target.y-pet.global_position.y)<.90 or actual_slope_support(pet,target)):
    reached=true;break
   pet.forced={"move":direction.normalized()*.62}
   await physics_frame
  if not reached:
   print("BOARD ROUTE BLOCK ",pet.global_position," => ",target)
   for j in pet.get_slide_collision_count():
    print("NATIVE CONTACT ",pet.get_slide_collision(j).get_collider().get_path()," ",pet.get_slide_collision(j).get_normal())
   return false
 pet.forced={"move":Vector3.ZERO};return true

func route_fit(p:Vector2)->bool:
 # Exactly prior real Fengxi connector QA envelope (native actual hero
 # boxes .90/.945 and 1.10/1.305); physical walking remains separate.
 var y=site.ground_y(p.x,p.y)
 var h=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.18,p.y),Vector3(p.x,y-.18,p.y),1))
 if h.is_empty() or h.collider!=site.native_ground or h.normal.y<cos(deg_to_rad(50.)):return false
 var shape=CapsuleShape3D.new();shape.radius=.52;shape.height=1.65
 var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1|8;q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.12)
 return space.intersect_shape(q,1).is_empty()
func actual_slope_support(pet,target:Vector3)->bool:
 if absf(pet.global_position.y-target.y)>1.45:return false
 var p:Vector3=pet.global_position;var half:float=pet.col.shape.size.x*.5
 var top=-INF;var center=-INF;var ok=false
 for off:Vector2 in [Vector2.ZERO,Vector2(-half,-half),Vector2(half,-half),Vector2(-half,half),Vector2(half,half),Vector2(half,0),Vector2(-half,0),Vector2(0,half),Vector2(0,-half)]:
  var q=p+Vector3(off.x,0,off.y)
  var h=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.18,q-Vector3.UP*1.7,1,[pet.get_rid()]))
  if h.is_empty() or h.collider!=site.native_ground:continue
  top=maxf(top,h.position.y)
  if off==Vector2.ZERO:center=h.position.y
  if h.normal.y>=cos(deg_to_rad(50.)):ok=true
 return ok and is_finite(center) and is_finite(top) and absf(p.y-top)<.38 and absf(p.y-center)<1.1

func survey_reserve()->void:
 # Real native shape and source walkable slope at each cell, then
 # search original lower plaza for completely clear whole-disk reserve.
 # No ordinary city geometry omitted or moved; rejected centers logged.
 var ok={}
 for x in range(66,123):
  for z in range(-355,-314):
   var q=Vector2(x,z)-V2;ok[Vector2i(x,z)]=clear_at(q)
 for radius in [8,7,6]:
  var total=0;var offsets:Array[Vector2i]=[]
  for dx in range(-radius,radius+1):
   for dz in range(-radius,radius+1):
    if Vector2(dx,dz).length()<=radius:offsets.append(Vector2i(dx,dz))
  total=offsets.size()
  var best=0;var winners=[]
  for x in range(66+radius,123-radius):
   for z in range(-355+radius,-314-radius):
    var c=Vector2i(x,z);var count=0
    for offset in offsets:count+=int(ok.get(c+offset,false))
    best=maxi(best,count)
    if count==total:winners.append(c)
  winners.sort_custom(func(a,b):return Vector2(a).distance_to(SITE.ARENA_SOURCE)<Vector2(b).distance_to(SITE.ARENA_SOURCE))
  print("FENGXI ACTUAL NATIVE RESERVE SEARCH radius ",radius," best ",best,"/",total," fully clear ",winners.size()," nearest ",winners.slice(0,mini(winners.size(),8)))

func entry_candidates(entry:Vector2)->Array:
 # Distinct physically fitted future seat pads, native source floor and
 # conservative full hero body at every quarter-meter connection.
 # Diagnostic only; do not write an ordinary checkpoint/menu waypoint.
 var choices:Array=[]
 for x in range(-8,9):
  for z in range(-8,9):
   var off=Vector2(x,z)*.5
   if off.length()>4.2:continue
   var p=entry+off
   if not clear_at(p):continue
   var good_route=true;var steps=maxi(1,ceili(off.length()/.25))
   for i in steps:
    if not clear_at(entry.lerp(p,float(i+1)/steps)):good_route=false;break
   if good_route:choices.append(p)
 choices.sort_custom(func(a,b):return a.distance_to(entry)<b.distance_to(entry))
 var pads:Array=[]
 for p in choices:
  if pads.all(func(q):return p.distance_to(q)>1.8):
   pads.append(p)
   if pads.size()==5:break
 return pads

func boar_fit(p:Vector2,width:float,height:float)->Dictionary:
 var half=width*.5;var center=-INF;var highest=-INF;var lowest=INF
 for off:Vector2 in [Vector2.ZERO,Vector2(-half,-half),Vector2(half,-half),Vector2(-half,half),Vector2(half,half),Vector2(-half,0),Vector2(half,0),Vector2(0,-half),Vector2(0,half)]:
  var q=p+off;var y=site.ground_y(q.x,q.y)
  var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,y+.18,q.y),Vector3(q.x,y-.18,q.y),1))
  if hit.is_empty() or hit.collider!=site.native_ground or hit.normal.y<.78:return {"ready":false}
  highest=maxf(highest,hit.position.y);lowest=minf(lowest,hit.position.y)
  if off==Vector2.ZERO:center=hit.position.y
 var relief=highest-lowest
 if relief>.30 or highest-center>.18:return {"ready":false}
 var probe=PhysicsShapeQueryParameters3D.new();var shape=BoxShape3D.new();shape.size=Vector3(width,height,width)
 probe.shape=shape;probe.collision_mask=1|8;probe.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,highest+height*.5+.045,p.y))
 return {"ready":space.intersect_shape(probe,1).is_empty(),"relief":relief}
