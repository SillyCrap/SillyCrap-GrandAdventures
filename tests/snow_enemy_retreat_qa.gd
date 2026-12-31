extends SceneTree
## Genuine production director + two authentic enemy rigs on original baked high land.
const FIX=preload("res://tests/snow_enemy_baked_terrain_qa.gd")
var DIRECTOR:Script
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func ground(d:Node3D,uv:Vector2)->Vector3:
 var p:=Vector3(uv.x,d.high.land_face_y(uv.x,uv.y),uv.y)
 var hit:Dictionary=d._ground(p,2.8,false)
 return hit.position+Vector3.UP*.025 if not hit.is_empty() else Vector3.INF
func run()->void:
 DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
 var game=root.get_node("Game")
 game.reset()
 var host=FIX.MainFixture.new();root.add_child(host)
 var high=FIX.TerrainSlice.new();high.name="High";host.add_child(high);high.build();host.level.high=high
 var p=FIX.Traveller.new()
 var c:=CollisionShape3D.new()
 var shape:=CapsuleShape3D.new();shape.radius=.25;shape.height=1.;c.shape=shape;c.position.y=.5;p.add_child(c)
 host.add_child(p);p.position=Vector3(0.,50.,-220.)
 var seat=FIX.Seat.new();seat.pet=p;host.players.append(seat)
 await physics_frame;await physics_frame
 var d= DIRECTOR.new().setup(host,4,true);host.add_child(d);d.set_physics_process(false)
 await physics_frame;d._physics_process(1./60.)
 var id:="snow_east_approach";var data:Dictionary=d.selected_stretch(id)
 check(not data.is_empty(),"actual baked road selected")
 if data.is_empty():quit(1);return
 var axis:Vector2=data.axis.normalized()
 var edge:Vector2=d._axis_edge(data,-1.)
 for i in 12:
  var uv:=edge+axis*(-1.5+.4*i)
  var at:=ground(d,uv)
  if not at.is_finite():break
  p.global_position=at
  await physics_frame;d._physics_process(1./60.)
  if d.pack_for(id).size()==3:break
 var old:Array=d.pack_for(id).duplicate()
 check(old.size()==3,"genuine entry activates two eyes and commander")
 if old.size()!=3:quit(1);return
 await create_timer(2.).timeout
 check(old.all(func(a):return is_instance_valid(a) and a.emerge_left==0.),"authentic rigs completed real emergence")
 p.global_position=Vector3(1000.,50.,1000.)
 await physics_frame;d._physics_process(1./60.)
 for i in 14:d._physics_process(.1)
 check(d.pack_for(id).is_empty() and not d.zones[id].active and game.snow_zone_ready(id),"genuine far departure plus grace resets incomplete attempt without awarding clear")
 check(old.all(func(a):return is_instance_valid(a) and a.burrow_left>0. and not a.is_in_group("snow_ambush_enemy")),"all three old actors start harmless retreat")
 check(not d.accept_enemy_strike(old[0],p,Vector3.RIGHT,1.),"retreat cannot strike a player")
 await physics_frame;await physics_frame
 check(old.all(func(a):return is_instance_valid(a) and a.collision_layer==0 and a.collision_mask==0),"retreat collision removed")
 await create_timer(.25).timeout
 check(old.all(func(a):return is_instance_valid(a) and a.mesh_root.position.y<a.burrow_from-.1),"actual rig roots sink visibly into snow")
 await create_timer(.65).timeout
 check(old.all(func(a):return not is_instance_valid(a)),"retreat visuals free after the brief effect")
 check(d.remaining_hits(id,1)==3,"personal health resets on safe exit")
 host.queue_free();await process_frame
 print("SNOW RETREAT ",checks-failures,"/",checks)
 quit(1 if failures else 0)
