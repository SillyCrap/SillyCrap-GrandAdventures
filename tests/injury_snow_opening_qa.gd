extends SceneTree
class Level extends RefCounted:
 var high:Node3D
 var campfires:Array=[]
class High extends Node3D:
 func land_face_y(_x:float,_z:float)->float:return 0.
class Seat extends RefCounted:
 var slot:=1
 var pet
 var remote:=false
 var leaving:=false
class Host extends Node3D:
 var state:=1
 var guest:=false
 var net
 var exploration_map
 var level:=Level.new()
 var players:Array=[]
 func is_playing()->bool:return true
 func player(slot:int):
  for seat in players:
   if seat.slot==slot:return seat
  return null
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
 checks+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+msg)
func floor_at(parent:Node3D,at:Vector3)->StaticBody3D:
 var body:=StaticBody3D.new()
 var col:=CollisionShape3D.new()
 var box:=BoxShape3D.new();box.size=Vector3(30,2,30)
 col.shape=box;body.position=at-Vector3.UP
 body.add_child(col);parent.add_child(body)
 return body
func native_pack(d:Node3D,id:String,at:Vector3,p:Node3D):
 var a=load("res://scripts/snow_enemy.gd").new().build(d,id,at,true,1,id=="opening_lowland_approach")
 d.add_child(a)
 a.set_physics_process(false);a.emerge_left=0.;a.mesh_root.position.y=0.;a.collision_layer=1
 var group:Dictionary=d.zones[id]
 group.pack=[a];group.active=true;group.occupants={1:p};group.health={1:3}
 p.global_position=at+Vector3.RIGHT*1.05
 await physics_frame
 return a
func run():
 var game=root.get_node("Game");game.reset()
 var host:=Host.new();root.add_child(host)
 var high:=High.new();host.add_child(high);host.level.high=high
 var floor1:=floor_at(high,Vector3(104,0,-275));floor1.name="Ground"
 var floor2:=floor_at(high,Vector3(-125.1,-31.55,-59.2));floor2.name="OpeningTestGround"
 var p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true
 host.add_child(p);p.set_physics_process(false)
 var seat:=Seat.new();seat.pet=p;host.players.append(seat)
 var d=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,317,true);host.add_child(d);d.set_physics_process(false)
 var id:="snow_east_approach"
 d.zones[id].stretch={"bounds":Rect2(94,-285,20,20),"center":Vector2(104,-275),"axis":Vector2.RIGHT,"base_y":0.0}
 var actor=await native_pack(d,id,Vector3(104,.03,-275),p)
 check(d.accept_enemy_strike(actor,p,Vector3.RIGHT,1.0) and p.get_injury_health(&"snow:snow_east_approach")==2 and p.injury_orbit_active() and p._injury_effect.count==2,"actual ordinary enemy accepted strike starts two sprites")
 var serial:int=p._injury_serial
 check(not d.accept_enemy_strike(actor,p,Vector3.RIGHT,1.0) and p._injury_serial==serial,"duplicate enemy hit cannot trigger again")
 d.clock+=1.1
 check(d.accept_enemy_strike(actor,p,Vector3.RIGHT,1.0) and p._injury_effect.count==1,"second actual ordinary hit only Stiffles")
 d._reset_attempt(id)
 check(p.get_injury_health(&"snow:snow_east_approach")==3 and not p.injury_orbit_active(),"ordinary retreat/reset clears logical source and current visual")
 var opening=load("res://scripts/opening_story_ambush.gd").new().configure(host)
 host.add_child(opening);opening.set_physics_process(false)
 opening.current_ground=floor2
 var op_id:="opening_lowland_approach"
 var enemy=await native_pack(opening,op_id,Vector3(-125.1,-31.52,-59.2),p)
 check(opening.accept_enemy_strike(enemy,p,Vector3.RIGHT,1.0) and p.get_injury_health(&"snow:opening_lowland_approach")==2 and p._injury_effect.count==2,"opening native actor inherits authoritative injury path")
 opening.clock+=1.1
 check(opening.accept_enemy_strike(enemy,p,Vector3.RIGHT,1.0) and p._injury_effect.count==1,"opening second accepted strike only Stiffles")
 opening._reset_attempt(op_id)
 check(p.get_injury_health(&"snow:opening_lowland_approach")==3 and not p.injury_orbit_active(),"opening abort/reset clears only its source")
 print("INJURY SNOW OPENING ",checks," checks ",failures," failures")
 quit(1 if failures else 0)
