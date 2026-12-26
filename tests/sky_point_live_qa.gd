extends SceneTree
class Hero extends Node3D:
 var roster_dormant:=false
 var controlled:=true
 var puppet:=false
class Host extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 var level=null
 func all_pets()->Array:return pets
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print("SKY LIVE ","PASS " if ok else "FAIL ",label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var host:=Host.new();host.name="Main";root.add_child(host)
 var hero:=Hero.new();host.add_child(hero)
 var a:=Camera3D.new();a.far=1000.;a.fov=62.;host.add_child(a);a.current=true
 var vp:=SubViewport.new();vp.size=Vector2i(800,600);vp.world_3d=root.world_3d;host.add_child(vp)
 var b:=Camera3D.new();b.far=1000.;vp.add_child(b);b.current=true;b.rotation.y=PI
 var ferry=load("res://scripts/props/dolphin_ferry.gd").new().build(host,Vector3(0,0,200),Vector3(20,50,270),Vector3(0,0,206),Vector3(20,50,276))
 host.add_child(ferry);ferry.set_process(false);ferry.set_physics_process(false)
 var sky=load("res://scripts/sky_dolphins.gd").new().build();host.add_child(sky);sky.set_process(false)
 for e in sky.whales+sky.far:e.node.position=Vector3(0,90,180)
 await process_frame
 check(not is_instance_valid(ferry.body) and ferry.get_node("Saddle").get_child_count()>0,"cold ferry only physical saddle and logical point")
 check(ferry._saddle_visuals.all(func(n):return not n.visible),"cold ferry harness is not drawn")
 host.players=[{"pet":hero,"vp":root}];host.pets=[hero]
 ferry._process(.25);sky._visual_tick()
 check(not is_instance_valid(ferry.body) and sky.whales.all(func(e):return e.body==null),"offscreen ferries and dolphins remain unloaded even within old range")
 var point:Vector3=ferry.position
 ferry.flying=0.25;ferry._ride_duration=20.;ferry._physics_process(.3)
 check(ferry.position.distance_to(point)>1. and ferry.flying>.25,"unseen actual ferry still advances along scheduled flight")
 ferry.flying=-1.;ferry.position=Vector3(0,0,200)
 host.players.append({"pet":hero,"vp":vp})
 ferry._process(.25);sky._visual_tick()
 check(is_instance_valid(ferry.body) and is_instance_valid(ferry.anim) and is_instance_valid(ferry.face),"second actual camera loads authentic dolphin")
 check(ferry._saddle_visuals.all(func(n):return n.visible),"saddle visuals restored with dolphin")
 check(sky.whales.any(func(e):return is_instance_valid(e.body)),"second camera acquires scenic dolphin")
 var old:WeakRef=weakref(ferry.body)
 host.players.pop_back();ferry._process(.25);sky._visual_tick()
 check(old.get_ref()==null and ferry.get_node("Saddle").get_child_count()>0,"turning out of all views frees model but not physical saddle")
 hero.position=Vector3(0,0,195);ferry._process(.25)
 check(is_instance_valid(ferry.body),"near boarding pin independent of camera facing")
 hero.position=Vector3.ZERO
 ferry.riders=[[hero,Vector3.ZERO]];ferry._process(.25)
 check(is_instance_valid(ferry.body),"occupied ride pin independent of camera facing")
 ferry.riders.clear();ferry._process(.25)
 check(not is_instance_valid(ferry.body),"after offscreen rider release ferry visual cold")
 print("SKY LIVE SUMMARY ",passed,"/",passed+failed)
 host.free();await process_frame;quit(1 if failed else 0)
