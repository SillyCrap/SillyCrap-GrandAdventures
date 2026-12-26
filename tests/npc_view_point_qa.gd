extends SceneTree
class Hero extends Node3D:
 var roster_dormant:=false
class MainFixture extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 func all_pets()->Array:return pets
var pass_count:=0
var fail_count:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 if ok:pass_count+=1
 else:fail_count+=1
 print("NPC POINT ","PASS " if ok else "FAIL ",label)
func pump(host,manager,predicate:Callable)->bool:
 var end:=Time.get_ticks_msec()+10000
 while Time.get_ticks_msec()<end:
  manager.tick(host,.2,true);await process_frame
  if predicate.call():return true
 return false
func run()->void:
 var host:=MainFixture.new();root.add_child(host)
 var hero:=Hero.new();host.add_child(hero)
 var folk=load("res://scripts/folk.gd").new();folk.main=host
 var a=load("res://scripts/npc.gd").new().setup({"name":"Point Ram","role":"local","model":"ram","height":1.,"at":Vector3(0,0,100),"voice":"","stream_visual":true,"vary":false},folk)
 host.add_child(a);a.set_physics_process(false)
 var camera:=Camera3D.new();camera.far=1000.;host.add_child(camera);camera.current=true
 host.players=[{"pet":hero,"vp":root}];host.pets=[hero]
 var m=load("res://scripts/visual_stream.gd").new()
 m.tick(host,.2,true);await process_frame
 check(not a.has_visual() and m.report(host).pending==0,"within old radius but behind camera never requests asset")
 var clock_before:float=a.clock
 a._physics_process(.5)
 check(a.clock==clock_before+.5,"logical actor clock advances with model absent")
 camera.rotation.y=PI
 check(await pump(host,m,func():return a.has_visual()),"camera sees actual imported model without hero movement")
 var ref:WeakRef=weakref(a.model);var identity:int=a.get_instance_id()
 camera.rotation.y=0.
 check(await pump(host,m,func():return not a.has_visual()),"outside all view frusta releases actual rig within old radius")
 check(ref.get_ref()==null and a.get_instance_id()==identity,"logical character remains same identity")
 hero.position=Vector3(0,0,98)
 check(await pump(host,m,func():return a.has_visual()),"near interaction lease keeps actor/collider even behind camera")
 hero.position=Vector3.ZERO;a.extra["opening_story_target"]=Vector3(0,0,100)
 m.tick(host,.2,true)
 check(a.has_visual(),"opening story visual pin retained")
 a.extra.erase("opening_story_target")
 check(await pump(host,m,func():return not a.has_visual()),"completed story actor becomes cold again")
 print("NPC POINT SUMMARY ",pass_count,"/",pass_count+fail_count)
 host.free();folk.free();await process_frame;quit(1 if fail_count else 0)
