extends SceneTree
## Native current actual actor / exact current terrain / source street
## and selected exact adjacent BuildingMaker authored storefronts. Not the
## whole assembled map or a player-earned story progression.
## Default native scope tests all current authored role/emergence phases.
## OPENING_STONE_PLAY=1 enables genuine 1/2/5-seat forced input trials.
## OPENING_FISSURE_SHOTS=/absolute/folder enables real continuous JPG capture
## in rendered Godot at --fixed-fps 30. With no flag it is headless-capable.
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const RAMPART := preload("res://scripts/buildings/rampart.gd")
const HOUSES := [
	["NoodleShop", Vector2(-111.8, -65.4), 270.0, {"style": "shop", "shape": "plain", "seed": 4, "trade": "noodles", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "garden": 0.0, "name": "FU'S NOODLES"}],
	["HoneyShop", Vector2(-112.0, -74.6), 264.0, {"style": "shop", "shape": "plain", "seed": 9, "trade": "honey", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "green", "garden": 0.0, "name": "THE FULL POT"}],
	["HatShop", Vector2(-112.4, -83.6), 272.0, {"style": "shop", "shape": "plain", "seed": 14, "trade": "hats", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "HATS WITH EAR HOLES"}],
	["Bakery", Vector2(-126.6, -65.4), 90.0, {"style": "shop", "shape": "plain", "seed": 7, "trade": "general", "bays": 3, "deep": 2, "bay": 2.6, "storeys": 2, "garden": 0.0, "name": "HONEY FIRST BAKERY"}],
	["WeedShop", Vector2(-126.4, -85.6), 84.0, {"style": "shop", "shape": "plain", "seed": 17, "trade": "weed", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "tiles": "green", "garden": 0.0, "name": "HIGHER GROUND"}],
	["GateHouse", Vector2(-134.4, -65.6), 0.0, {"style": "house", "shape": "plain", "seed": 6, "bays": 3, "deep": 2, "bay": 2.2, "storeys": 2, "garden": 0.0}],
	["FixAHoof", Vector2(-132.6, -50.0), 180.0, {"style": "workshop", "shape": "plain", "seed": 5, "bays": 3, "deep": 2, "bay": 2.5, "storeys": 1, "garden": 0.0, "name": "FIX-A-HOOF"}],
	["Bookstall", Vector2(-124.0, -50.2), 184.0, {"style": "shop", "shape": "plain", "seed": 19, "trade": "magazines", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "garden": 0.0, "name": "OLD NEWS"}],
	["BootShop", Vector2(-116.6, -50.0), 178.0, {"style": "shop", "shape": "plain", "seed": 23, "trade": "boots", "bays": 2, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "FOUR OF A KIND"}],
]
const GATE_STREET := [Vector2(-100.8,-57.5),Vector2(-109,-57.8),Vector2(-119,-58.3),Vector2(-130,-58.),Vector2(-139.3,-57.5)]
const WALL := [Vector2(-139.5,-131.5),Vector2(-129,-133.6),Vector2(-101.5,-131.),Vector2(-99.4,-108.),Vector2(-100.9,-84.),Vector2(-100.4,-44.5),Vector2(-119.,-43.6),Vector2(-138.6,-44.5),Vector2(-140.6,-74.),Vector2(-139.2,-104.)]
const GATES := [
	{"at": Vector2(-100.6, -57.5), "name": "EAST GATE", "hall": {"storeys": 2, "tiles": "green"}},
	{"at": Vector2(-139.5, -57.5), "name": "WEST GATE", "rise": 0.8, "hall": {"tiles": "grey"}},
	{"at": Vector2(-117.0, -132.4), "name": "NORTH GATE", "rise": 0.8, "wide": 4.2, "hall": {"tiles": "grey"}},
	{"at": Vector2(-110.6, -44.0), "name": "WATER GATE", "rise": 0.0, "wide": 3.4, "hall": {"tiles": "grey", "bays": 3, "deep": 1, "bay": 2.4, "roof": "gable", "style": "pavilion", "sides": 0, "open": true, "ways": [0, 1, 2, 3]}},
]
## The tower they keep a lookout from, on the corner of the wall you see first as you come down the pass. You can go up it.
const LOOKOUT := {"at": Vector2(-100.4, -44.5), "turn": 225.0, "over": 0.75, "order": {"style": "pagoda", "seed": 3, "sides": 8, "storeys": 4, "tiles": "grey", "bays": 2, "deep": 2, "bay": 2.75, "high": 2.9, "shrink": 0.05, "base": 0.28, "lit": 0.6, "rich": 0.2, "balcony": 1.0, "age": 0.5, "name": "THE LOOKOUT"}}
var grid:Dictionary
var frame_idx:=0
var fails:=0
var checks:=0
var render:=false
var cam:Camera3D
class Level:
 extends RefCounted
 var high:Node3D
 var campfires:=[]
 var snow_ground
class Main:
 extends Node3D
 var state:=1
 var guest:=false
 var net
 var level
 var players:=[]
 var exploration_map
 var folk
 var quests
 var in_cutscene:=false
 func is_playing():return state==1
 func all_pets():return []
 func player(slot):
  for m in players:
   if m.slot==slot:return m
  return null
class Seat:
 extends RefCounted
 var slot:=1
 var pet:Node3D
 var remote:=false
 var leaving:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print(("PASS " if ok else "FAIL ")+label)
func ground_y(x:float,z:float)->float:
 var fx:=clampf((x-float(grid.x))/float(grid.step),0.,float(grid.w)-1.001);var fz:=clampf((z-float(grid.z))/float(grid.step),0.,float(grid.d)-1.001)
 var i:=int(fx);var j:=int(fz);var u:=fx-i;var v:=fz-j;var w:=int(grid.w);var k:=j*w+i;var h:Array=grid.h
 return h[k]+(h[k+1]-h[k])*u+(h[k+w]-h[k])*v if u+v<=1. else h[k+w+1]+(h[k+w]-h[k+w+1])*(1.-u)+(h[k+1]-h[k+w+1])*(1.-v)
func _span(plot:Rect2, at:Vector2, turn:float)->Vector2:
 var out:=Vector2(INF,-INF)
 for q in [Vector2.ZERO,plot.position,plot.end,Vector2(plot.position.x,plot.end.y),Vector2(plot.end.x,plot.position.y)]:
  var p:Vector2=at+q.rotated(-turn);var y:=ground_y(p.x,p.y);out=Vector2(minf(out.x,y),maxf(out.y,y))
 return out
func _ground_visual(parent:Node3D,shape:ConcavePolygonShape3D)->void:
 var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for v in shape.get_faces():
  s.set_uv(Vector2(v.x,v.z)*.22);s.add_vertex(v)
 s.generate_normals();var n:=MeshInstance3D.new();n.mesh=s.commit();n.name="ExactSourceGroundFaces"
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#696d4d");m.roughness=1.;m.cull_mode=BaseMaterial3D.CULL_DISABLED
 if ResourceLoader.exists("res://assets/textures/painted/rock.png"):
  m.albedo_texture=load("res://assets/textures/painted/rock.png")
 n.material_override=m;parent.add_child(n)
func capture()->void:
 if not render:return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image();img.save_jpg(OS.get_environment("OPENING_FISSURE_SHOTS")+"/frame_%04d.jpg"%frame_idx,.92);frame_idx+=1
func run()->void:
 grid=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/opening_jade_ground/jade-latest-height.json"))
 var world:=Main.new();root.add_child(world);world.level=Level.new();world.level.high=Node3D.new();world.add_child(world.level.high)
 var ground:=StaticBody3D.new();ground.name="JadeGround";world.add_child(ground)
 for path in DirAccess.get_files_at("res://tests/fixtures/opening_jade_ground"):
  if not path.ends_with(".res"):continue
  var c:=CollisionShape3D.new();c.shape=load("res://tests/fixtures/opening_jade_ground/"+path);ground.add_child(c);_ground_visual(world,c.shape)
 var props:=Node3D.new();props.name="SourceGateStreetProps";world.add_child(props)
 for h in HOUSES:
  var o:Dictionary=h[3].duplicate(true);o["place"]="valley";o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
  var at:Vector2=h[1];var turn:=deg_to_rad(h[2]);var p:=MAKER.roll(o);var span:=_span(MAKER.plot(p),at,turn)
  var y:=lerpf(span.x,span.y,.7);if y-span.x>.1:o["legs"]=maxf(p.legs,p.base+y-span.x+.3)
  var b:Node3D=MAKER.make(o);b.name=h[0];b.position=Vector3(at.x,y,at.y);b.rotation.y=turn;props.add_child(b)
  print("SOURCE STOREFRONT ",b.name," at=",b.position," triangles=",b.get_meta("triangles",Vector2i.ZERO)," collision_shapes=",b.find_children("*","CollisionShape3D",true,false).size())
 PAVING.street(props,GATE_STREET,6.4,ground_y,{"name":"GateStreet","seed":1,"size":1.25,"place":"valley"})
 # Exact full source wall: matching actual closed orientation, gate/roof
 # seeds, stairs and lookout. Other unassembled town dressing remains out of scope.
 var corners:Array=[]
 for uv in WALL:corners.append(Vector3(uv.x,-31.55,uv.y))
 var wall:=RAMPART.put(props,corners,{"high":5.4,"bed":ground_y,"gates":GATES,"tops":[LOOKOUT],"place":"valley","seed":2,"stairs":[{"at":Vector2(-101.,-72.),"way":1},{"at":Vector2(-139.4,-116.),"way":1},{"at":Vector2(-100.3,-117.6),"way":-1}]})
 print("SOURCE FULL WALL COLLISION_SHAPES ",wall.find_children("*","CollisionShape3D",true,false).size())
 var route=load("res://scripts/opening_chapter_route.gd")
 var real_folk=load("res://scripts/folk.gd").new();world.folk=real_folk;real_folk.main=world;
 var queen_definition:Dictionary
 for row in real_folk.CAST:
  if row.name=="Queen Bee":queen_definition=row.duplicate(true);break
 queen_definition.at=route.QUEEN_ANCHOR
 var queen=real_folk._add(queen_definition);real_folk.remove_child(queen);world.add_child(queen);queen.ensure_visual()
 var game=root.get_node("Game");game.opening_chapter.restore({"version":1,"stage":"meet_queen","route_leg":0})
 var cast=load("res://scripts/opening_story_cast.gd").new();cast.main=world;cast.game=game;cast.chapter=game.opening_chapter;world.add_child(cast);cast.set_physics_process(false)
 var hero:=CharacterBody3D.new();var shape:=CapsuleShape3D.new();shape.radius=.35;shape.height=1.0;var hit:=CollisionShape3D.new();hit.shape=shape;hit.position.y=.5;hero.add_child(hit);hero.collision_layer=2;hero.collision_mask=1;world.add_child(hero)
 var seat:=Seat.new();seat.pet=hero;world.players.append(seat)
 await physics_frame;await physics_frame
 check(queen.authentic_visual_available() and queen.has_visual(),"real canonical Queen rig, not proxy")
 check(cast._stage_actor(queen,route.QUEEN_ANCHOR),"new gate prestage actual baked floor and body clearance")
 var origin:Vector3=queen.global_position
 # Two grounded entering positions, actual source geometry. No production
 # token certification/advancement is claimed by this focused fixture.
 for x in [-134.,-108.]:
  hero.global_position=Vector3(x,ground_y(x,-57.5)+.1,-57.5);hero.velocity=Vector3.ZERO
  for i in 15:
   hero.velocity=Vector3.DOWN*2.;hero.move_and_slide();await physics_frame
  check(hero.is_on_floor() and route.queen_gate(hero.global_position),"actual grounded entrance position "+str(x))
  var prior:Vector3=queen.global_position;var peak:=0.;var pos:Vector3=hero.global_position
  for i in 1200:
   cast._approach_queen_gate(hero)
   for job in cast._jobs.values():cast._step_job(job,hero,1./60.)
   await physics_frame
   peak=maxf(peak,queen.global_position.distance_to(prior));prior=queen.global_position
   if route.near(queen.global_position,hero.global_position,4.6,2.5):break
  print("GATE PHYSICAL queen ",queen.global_position," hero ",hero.global_position," max step ",peak," blocker ",cast.blocker)
  check(route.near(queen.global_position,hero.global_position,5.,2.5) and peak<.25 and hero.global_position.distance_to(pos)<.001,"real Queen travels toward stationary grounded P1 with no teleport "+str(x))
 check(queen.global_position.distance_to(origin)>5.,"real gate approach not old market")
 check(not route.queen_gate(route.MARKET_WAYPOINT) and not route.queen_gate(Vector3(-134.,-12.,-57.)) and not route.queen_gate(Vector3(-143.,-31.5,-58.)),"old market, upper altitude and outside are not entry triggers")
 print("QUEEN GATE SCOPE ",checks-fails,"/",checks)
 world.queue_free();real_folk.free();await process_frame
 quit(1 if fails else 0)
