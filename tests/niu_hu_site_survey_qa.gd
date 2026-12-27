extends SceneTree
var SURVEY
var lv
var chart
var space:PhysicsDirectSpaceState3D
const SCAN_CANDIDATES:Array[Vector2]=[Vector2(-26,-12),Vector2(-26,-13),Vector2(-25,-14),Vector2(-27,-11),Vector2(-26,-11),Vector2(-26,-10),Vector2(-33,-21),Vector2(-32,-21),Vector2(-31,-21),Vector2(-30,-21),Vector2(-43,-10)]
var good:=0
var bad:=0
func _initialize()->void:
 create_timer(300.).timeout.connect(quit.bind(2))
 run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print("NIU SITE ","PASS " if ok else "FAIL ",label);return ok
func run()->void:
 seed(42)
 SURVEY=load("res://scripts/world/niu_hu_site_survey.gd")
 chart=load("res://scripts/exploration_map.gd").new()
 var level_source=load("res://scripts/level.gd")
 var registry=load("res://scripts/world/alternate_dimension_location_registry.gd")
 var box:AABB=SURVEY.measure_model()
 check(SURVEY.source_contract() and registry.capture_for(SURVEY.ID).site==SURVEY.SITE,"actual separate owner capture location + legacy start contract")
 check(box.size.x>1. and box.size.y>1.4 and box.size.z>1.8 and SURVEY.clearance_radius(box)>=2.,"authentic detached source model "+str(box))
 var fake:=Node3D.new()
 check(not SURVEY.inspect_pocket(fake,chart,Vector2(-26,-12),box).placement_ready,"unmounted level fails closed")
 fake.free()
 lv=level_source.new();lv.name="SurveyLevel";root.add_child(lv)
 var began=Time.get_ticks_msec()
 lv._build_base_paths();print("NIU SITE base ",Time.get_ticks_msec()-began)
 lv._build_terrain({});print("NIU SITE terrain ",Time.get_ticks_msec()-began)
 lv._build_lantern({});print("NIU SITE town ",Time.get_ticks_msec()-began)
 lv._build_river();lv._build_farm({})
 lv._build_lower_approaches({});lv._build_valley({});lv._build_hollow();lv._details();lv._trees()
 print("NIU SITE adjacent region ",Time.get_ticks_msec()-began)
 for node in lv.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 6:await physics_frame
 space=lv.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(lv,["lantern_town"])
 check(SURVEY.valid_level(lv,chart),"exact mounted level, LanternTown and lower source owners")
 var game=root.get_node("Game")
 var wallet=game.wallet_save()
 var cards=game.tarot_save()
 var before=[]
 for seat in range(1,6):before.append(game.checkpoint_for(seat))
 var ret:Dictionary=SURVEY.inspect_return(lv,chart)
 check(ret.return_ready and not ret.portal_ready,"exact old Lantern Town existing five registered native checkpoint pads")
 if ret.return_ready:print("NIU SITE RETURN ",ret)
 var fits=[]
 for p:Vector2 in SCAN_CANDIDATES:
  var row:Dictionary=SURVEY.inspect_pocket(lv,chart,p,box)
  print("NIU SITE CANDIDATE ",p," ",row)
  if row.placement_ready:fits.append(row)
 check(not fits.is_empty(),"at least one distinct native shoulder fits model clearance + road/town setbacks")
 var nominated:Dictionary=SURVEY.inspect_prepared(lv,chart)
 check(nominated.placement_ready and not nominated.portal_ready and not nominated.capture_ready and nominated.public_return.return_ready and nominated.at.is_equal_approx(fits[0].at),"single nominated exact source site remains geometry-only with existing return")
 check(not SURVEY.inspect_pocket(lv,chart,Vector2(0,6),box).placement_ready,"old spawn itself not a capture placement")
 check(not SURVEY.inspect_pocket(lv,chart,Vector2(-285,-16),box).placement_ready,"new home excluded")
 check(not SURVEY.inspect_pocket(lv,chart,Vector2(-30,-6),box).placement_ready,"actual public West Pass road excluded")
 check(not SURVEY.inspect_pocket(lv,chart,Vector2(-26,-12),AABB()).placement_ready,"missing model fails closed")
 check(SURVEY.inspect_pocket(lv,chart,Vector2(-31,-21),box).reason=="ordinary_goat_shrine","actual older shrine lift yard excluded")
 check(not SURVEY.inspect_pocket(lv,chart,Vector2(-43,-10),box).placement_ready,"Dusty tent verge excluded")
 check(game.wallet_save()==wallet and game.tarot_save()==cards,"survey grants no wallet or Tarot state")
 var after=[]
 for seat in range(1,6):after.append(game.checkpoint_for(seat))
 check(before==after,"no survey checkpoint mutation")
 if not ret.return_ready or fits.is_empty():finish();return
 var graph:=build_graph()
 var from:Vector3=ret.pads[0]-Vector3.UP
 var start:=graph.get_closest_point(from)
 var selected=false
 for candidate in fits:
  if not candidate.at.is_equal_approx(nominated.at):continue
  var at:Vector3=candidate.at
  var goal:=graph.get_closest_point(at)
  var path:PackedVector3Array=graph.get_point_path(start,goal)
  if path.size()<2 or path[-1].distance_to(at)>.9 or path[0].distance_to(from)>.9:continue
  print("NIU SITE ROUTE ",at," points=",path.size()," from=",path[0]," to=",path[-1]," path=",path)
  var pass_both=true
  for who in ["stiffles","larry"]:
   var pet=load("res://scripts/pet.gd").new()
   pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
   pet.global_position=ret.pads[0];pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
   for tick in 30:await physics_frame
   var ok=await walk(pet,path)
   check(ok,who+" real native Pet reaches shoulder on foot")
   if ok:
    var back:=path.duplicate();back.reverse()
    ok=await walk(pet,back)
    check(ok,who+" returns on foot to original public checkpoint")
   pass_both=pass_both and ok
   pet.queue_free();await process_frame
  if pass_both:
   print("NIU SITE SELECTED ",at," ",candidate)
   selected=true
   break
 check(selected,"at least one nominated site reached and returned by both actual heroes")
 # Actual walking may pass an existing checkpoint; survey call itself was
 # read-only. No new checkpoint registration or capture inventory occurs.
 check(get_nodes_in_group("dimension_capture").is_empty() and lv.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture beast or portal instantiated")
 finish()
func build_graph()->AStar3D:
 var graph:=AStar3D.new()
 var points={}
 var step:=.7
 for ix in range(-67,13):
  for iz in range(-34,17):
   var uv:=Vector2(ix*step,iz*step)
   if uv.distance_to(Vector2(4.,2.))<1.0:continue
   var nominal:float=lv.terrain.ground_y(uv.x,uv.y)
   var h:Dictionary=SURVEY.floor_at(lv,uv)
   if h.is_empty() or h.normal.y<.70 or absf(h.position.y-nominal)>.65:continue
   var capsule:=CapsuleShape3D.new();capsule.radius=.48;capsule.height=1.78
   var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1|8|(1<<22);q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*1.03)
   if not space.intersect_shape(q,1).is_empty():continue
   var id:=graph.get_available_point_id()
   graph.add_point(id,h.position);points[Vector2i(ix,iz)]=id
 for key:Vector2i in points:
  var a:int=points[key]
  for offset:Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
   var other:=key+offset
   if not points.has(other):continue
   var b:int=points[other]
   if absf(graph.get_point_position(a).y-graph.get_point_position(b).y)>.39:continue
   graph.connect_points(a,b)
 print("NIU SITE route graph ",graph.get_point_count())
 return graph
func walk(pet,path:PackedVector3Array)->bool:
 var i:=0
 var stalled:=0
 var best:=INF
 for tick in 4800:
  if i>=path.size():
   pet.forced={"move":Vector3.ZERO};return true
  var gap:Vector3=path[i]-pet.global_position
  var horizontal:=Vector2(gap.x,gap.z).length()
  if horizontal<.42:
   if absf(gap.y)>.85:
    print("NIU SITE wrong height ",pet.global_position," expected ",path[i])
    return false
   i+=1;stalled=0;best=INF;continue
  if horizontal<best-.02:best=horizontal;stalled=0
  else:stalled+=1
  if stalled>100:
   print("NIU SITE stuck ",pet.global_position," target ",path[i])
   return false
  pet.forced={"move":Vector3(gap.x,0,gap.z).normalized()*.6}
  await physics_frame
 return false
func finish():
 print("NIU SITE SUMMARY ",good,"/",good+bad)
 lv.queue_free()
 await process_frame
 quit(1 if bad else 0)
