extends SceneTree
## Genuine source enemy models and buried collision state, actual baked Jade
## street, native host P1 skip path. Compact world shell, no chapter authority.
class CameraShell extends Node3D:
 var cam:Camera3D
 var arm:SpringArm3D
 var menu_input_blocked:=false
 var pending_drag:=Vector2.ZERO
 func _clear_of_the_land(_from:Vector3,eye:Vector3)->Vector3:return eye
class Seat:
 var slot:=1
 var pet
 var remote:=false
 var leaving:=false
 var vp:SubViewport
 var view:Control
 var cam:CameraShell
class FolkShell:
 var by_name:Dictionary={}
class Board extends Node3D:
 var players:Array=[]
 var guest:=false
 var net
 var in_cutscene:=false
 var folk=FolkShell.new()
 func is_playing():return true
 func player(i:int):return players[i-1] if i<=players.size() else null
 func menu_for(_i):return null
class FixtureProducer extends Node3D:
 func _playing():return true
 func _ground(at:Vector3,rise:=1.9,_walk:=false)->Dictionary:
  return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*rise,at-Vector3.UP*rise,1))
var n:=0
var bad:=0
func check(ok:bool,label:String):
 n+=1
 if not ok:bad+=1
 print("PRECOMBAT SKIP ","PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
 var board=Board.new();root.add_child(board)
 var floor=StaticBody3D.new();board.add_child(floor)
 for path in DirAccess.get_files_at("res://tests/fixtures/opening_jade_ground"):
  if not path.ends_with(".res"):continue
  var col=CollisionShape3D.new();col.shape=load("res://tests/fixtures/opening_jade_ground/"+path);floor.add_child(col)
 var seat=Seat.new();board.players.append(seat)
 var hero=load("res://scripts/pet.gd").new()
 hero.controlled=true;hero.who="stiffles";hero.char_name="Stiffles";hero.prefix="p1_";hero.body_h=1.1
 var model=load("res://assets/models/stiffles.glb").instantiate()
 hero.add_child(model);hero.model=model;hero.anim=model.find_child("AnimationPlayer",true,false)
 var shape=CollisionShape3D.new();var b=BoxShape3D.new();b.size=Vector3(.7,1.1,.8);shape.shape=b;shape.position.y=.55;hero.add_child(shape);hero.col=shape
 board.add_child(hero);hero.set_physics_process(false);seat.pet=hero
 seat.view=Control.new();seat.view.size=Vector2(800,480);board.add_child(seat.view)
 seat.vp=SubViewport.new();seat.vp.size=Vector2i(800,480);seat.vp.world_3d=board.get_world_3d();seat.view.add_child(seat.vp)
 seat.cam=CameraShell.new();seat.vp.add_child(seat.cam);seat.cam.arm=SpringArm3D.new();seat.cam.arm.collision_mask=1;seat.cam.add_child(seat.cam.arm);seat.cam.cam=Camera3D.new();seat.cam.add_child(seat.cam.cam);seat.cam.cam.make_current()
 var producer=FixtureProducer.new();board.add_child(producer)
 await physics_frame
 var hit:Dictionary=producer._ground(Vector3(-128.,-31.5,-56.8),5.)
 check(not hit.is_empty(),"real baked Jade street support")
 if hit.is_empty():quit(1);return
 hero.global_position=hit.position+Vector3.UP*.1
 var enemy_source=load("res://scripts/snow_enemy.gd")
 var pack:Array=[]
 for i in 3:
  var sample=producer._ground(hit.position+Vector3(3.+i*.6,0.,(float(i)-1.)*1.1),3.)
  if sample.is_empty():quit(1);return
  var enemy=enemy_source.new().build(producer,"opening_lowland_approach",sample.position,i==2,1,true)
  producer.add_child(enemy);enemy.set_physics_process(false);pack.append(enemy)
 var code=OS.get_environment("DIRECTOR_SCRIPT")
 if code.is_empty():code="res://scripts/story/opening_cinematics.gd"
 var director=load(code).new().setup(board,root.get_node("Game"));board.add_child(director);director.set_physics_process(false);director.set_process(false)
 check(director.begin_precombat(producer,pack,707),"actual precombat accepts three genuine actors and safe lens")
 if director.beat!="precombat":quit(1);return
 check(pack.all(func(a):return a.collision_layer==0 and not a.is_physics_processing() and a.emerge_left>0.),"all actors held buried")
 director._tick_precombat(1.21)
 check(director.scene_voice.last_key=="father_snow_discovery","actual original narrator asset")
 director._skip_current_scene()
 check(director.token==0 and not hero.frozen and not seat.cam.menu_input_blocked and seat.vp.get_camera_3d()==seat.cam.cam,"P1 skip releases owned camera and player")
 check(pack.all(func(a):return a.is_physics_processing() and a.emerge_left>0. and a.life==a.maximum_life),"same living actor objects resume before combat")
 check(pack.all(func(a):return is_instance_valid(a.get_node_or_null("OpeningStoneFissure"))),"source stone emergence retained on early skip")
 for enemy in pack:enemy.set_physics_process(false)
 check(not director.begin_precombat(producer,pack,708),"one introductory prelude never loops on encounter retry")
 print("PRECOMBAT SKIP QA ",n-bad,"/",n)
 quit(1 if bad else 0)
