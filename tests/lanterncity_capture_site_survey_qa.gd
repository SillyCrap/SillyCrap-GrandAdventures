extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var SURVEY
var good:=0
var bad:=0
var space:PhysicsDirectSpaceState3D
const BOUNDS=Rect2(40,-460,140,205)
var level
var city
var high
var chart
func _initialize():
 create_timer(440.).timeout.connect(quit.bind(2))
 run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print("FENGXI SITE ","PASS " if ok else "FAIL ",label);return ok
func run():
 SURVEY=load("res://scripts/world/lanterncity_capture_site_survey.gd")
 seed(42)
 level=load("res://scripts/level.gd").new();root.add_child(level)
 high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";level.high=high;level.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 var land=Node3D.new();land.name="Land";high.add_child(land);var body=StaticBody3D.new();body.name="Ground";land.add_child(body);body.add_to_group("land")
 var it=high.rock.land();var count=0
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(BOUNDS):continue
  SKIN.show(land,body,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
 var things=DRESS.make_things(it,land)
 for k in DRESS.chosen(it):
  if k.get("near",false) or not high.rock.strewn.has(k.name):continue
  var paint=DRESS.material(it,k)
  for q in high.rock.strewn[k.name]:
   if not q[2].any(func(row):return BOUNDS.grow(12).has_point(Vector2(row[0].origin.x,row[0].origin.z))):continue
   DRESS.put_batch(it,land,things,k,q,paint)
 print("MOUNT ",count," cells ",things.list.size()," scatter")
 city=load("res://scripts/world/city_place.gd").new().prepare(high,{});high.add_child(city)
 chart=load("res://scripts/exploration_map.gd").new();chart.register_landmarks(level)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["three_lantern_city"])
 var box=SURVEY.measure_model()
 print("CONTRACT ",SURVEY.source_contract()," VALID ",SURVEY.valid_level(level,chart)," MODEL ",box," R ",SURVEY.radius_for(box))
 print("FIRE ",SURVEY.inspect_public_approach(level,chart))
 var vis=SURVEY.visual_sources(level)
 print("VIS ",vis.get("baked_count")," ",vis.get("city_mesh_count"))
 check(SURVEY.source_contract(),"owner direct Fengxi mapping, separate Tarot 19 and lower Lantern Town")
 check(box.size.x>.9 and box.size.y>1.3 and box.size.z>1.9 and SURVEY.radius_for(box)>1.7,"actual detached authentic native model "+str(box))
 check(SURVEY.valid_level(level,chart),"actual resident Three Lantern City owner and authored high floor")
 var fake:=Node3D.new()
 check(not SURVEY.inspect_pocket(fake,chart,Vector2(87,-293),box,vis).placement_ready,"fake/unmounted owner fails closed");fake.free()
 var game=root.get_node("Game")
 var wallet=game.wallet_save();var cards=game.tarot_save();var before=[]
 for slot in range(1,6):before.append(game.checkpoint_for(slot))
 var ret:Dictionary=SURVEY.inspect_public_approach(level,chart)
 check(ret.approach_ready and not ret.return_ready and not ret.portal_ready,"five original native city public pads, no new return authority")
 if not ret.approach_ready:finish();return
 check(vis.ok and vis.baked_count>500 and vis.city_mesh_count>250 and vis.city_land_count>10,"native baked prop inventory, city mesh and the city's own trees and rocks replay "+str([vis.get("baked_count"),vis.get("city_mesh_count"),vis.get("city_land_count")]))
 if not vis.ok:finish();return
 var nominee:Dictionary=SURVEY.inspect_prepared(level,chart)
 print("FENGXI SITE NOMINATED ",nominee)
 check(nominee.placement_ready and not nominee.portal_ready and not nominee.capture_ready and not nominee.return_ready and nominee.public_approach.approach_ready,"native review pocket, no portal/capture/return admission")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(87,-339),box,vis).placement_ready,"existing public fire and plaza protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(121,-335),box,vis).placement_ready,"east gate market street protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(150,-335),box,vis).placement_ready,"native highway and freight dogleg protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(163,-335),box,vis).placement_ready,"pirate freight access protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(-23,-423),box,vis).placement_ready,"Monk sanctuary outside separate city shoulder")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(58,-441),box,vis).placement_ready,"real Cheeks training-camp approach protected")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(87,-293),AABB(),vis).placement_ready,"missing authentic model fails closed")
 check(not SURVEY.inspect_pocket(level,chart,Vector2(87,-293),box,{}).placement_ready,"missing visual source fails closed")
 var empty_coverage:Dictionary=vis.duplicate();empty_coverage.resident={}
 check(not SURVEY.inspect_pocket(level,chart,SURVEY.PREPARED_POINT,box,empty_coverage).placement_ready,"cold/nonresident actual baked scatter fails closed")
 empty_coverage.clear()
 check(game.wallet_save()==wallet and game.tarot_save()==cards,"survey grants no wallet or Tarot progress")
 var after=[]
 for slot in range(1,6):after.append(game.checkpoint_for(slot))
 check(before==after,"survey does not mutate checkpoints")
 if not nominee.placement_ready:finish();return
 # (That you can walk there and back: fengxi_connector_qa.gd.)
 vis.clear()
 check(get_nodes_in_group("dimension_capture").is_empty() and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture or portal instantiated")
 finish()

func finish():
 print("FENGXI SITE SUMMARY ",good,"/",good+bad)
 level.queue_free()
 for i in 10:await process_frame
 level=null;high=null;city=null;chart=null;space=null
 for i in 5:await physics_frame
 for i in 10:await process_frame
 quit(1 if bad else 0)
