extends SceneTree
class Hero extends Node3D:
 var roster_dormant:=false
 var controlled:=true
class Host extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 var level=null
 func all_pets()->Array:return pets
class Ground extends Node3D:
 func ground_y(_x:float,_z:float)->float:return 0.0
 func land_face_y(_x:float,_z:float)->float:return 0.0
var passed:=0
var failed:=0
func expect(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print("SPECIAL NPC ", "PASS " if ok else "FAIL ",label)
func _initialize()->void:call_deferred("_go")
func _go()->void:
 var host:=Host.new();host.name="Main";root.add_child(host)
 var land:=Ground.new();host.add_child(land)
 var hero:=Hero.new();hero.add_to_group("pet");host.add_child(hero)
 # No actual seats during title, as in production.
 var flock=load("res://scripts/props/flock.gd").new().build(Vector3.ZERO,[])
 host.add_child(flock);flock.set_process(false)
 expect(flock.birds.size()==18 and flock.birds[0].node.get_child_count()==0,"all flock roots present, zero cold skeletal bird models")
 var sky=load("res://scripts/sky_dolphins.gd").new().build()
 host.add_child(sky);sky.set_process(false)
 expect(sky.whales.size()==2 and sky.far.size()==6 and sky.whales.all(func(d):return d.body==null),"sky flight logic ready without cold dolphin rigs")
 var ferry=load("res://scripts/props/dolphin_ferry.gd").new().build(host,Vector3(0,40,0),Vector3(80,70,50),Vector3(0,40,6),Vector3(80,70,56))
 host.add_child(ferry);ferry.set_process(false);ferry.set_physics_process(false)
 expect(ferry.body==null and ferry.get_node_or_null("Saddle")!=null,"passenger collision saddle remains present independently of unloaded visual")
 var tarn=load("res://scripts/tarn_shore_life.gd").new()
 tarn.shelf=Vector3.ZERO;tarn.entry=Vector3(0,0,2);tarn.into=Vector3.FORWARD;tarn.flats.resize(21)
 host.add_child(tarn);tarn._make();tarn.set_process(false)
 expect(tarn.bird==null,"pond penguin not loaded until viewer enters")
 var shop=load("res://scripts/two_spoons_station.gd").new();shop.terrain=land
 host.add_child(shop);shop.set_process(false)
 var attendant=shop._actor("badger_patrol",shop,Vector3.ZERO,0.0,1.12,"StationAttendant")
 expect(is_instance_valid(attendant) and attendant.get_child_count()==0,"station logical anchor is not a cold imported model")
 var camera:=Camera3D.new();camera.far=1000.;host.add_child(camera);camera.current=true
 host.players=[{"pet":hero,"cam":null,"vp":root,"remote":false,"leaving":false}];host.pets=[hero]
 hero.position=Vector3(0,0,2)
 flock._process(.5)
 expect(flock.birds.all(func(e):return e.node.has_meta("penguin_skeleton")),"all 18 authentic mini penguin rigs mounted near player")
 var flock_old:WeakRef=weakref(flock.birds[0].node.get_meta("penguin"))
 camera.position=hero.position;camera.look_at(ferry.global_position,Vector3.FORWARD)
 ferry._process(.5)
 expect(is_instance_valid(ferry.body) and is_instance_valid(ferry.anim) and is_instance_valid(ferry.face),"near ferry restores authentic rig, fly animation and blink")
 var ferry_old:WeakRef=weakref(ferry.body)
 camera.look_at(sky.whales[0].node.global_position)
 sky._visual_tick()
 expect(sky.whales.any(func(d):return is_instance_valid(d.body)),"near scenic dolphins have authentic fly rigs")
 tarn._process(.5)
 expect(is_instance_valid(tarn.bird) and is_instance_valid(tarn.anatomy.sk),"near pond loads actual scenic skeleton")
 shop._process(.5)
 expect(attendant.get_child_count()==1 and attendant.find_child("AnimationPlayer",true,false)!=null,"near station restores actual officer and animated idle")
 hero.position=Vector3(2400,0,2400)
 camera.position=hero.position
 flock._process(.5);sky._visual_tick();ferry._process(.5);tarn._process(.5);shop._process(.5)
 expect(flock.birds.all(func(e):return e.node.get_child_count()==0) and flock_old.get_ref()==null,"flock actual rig nodes released outside view")
 expect(sky.whales.all(func(d):return d.body==null) and sky.far.all(func(d):return d.body==null),"all distant scenic dolphin rigs released while logical routes remain")
 expect(ferry.body==null and ferry_old.get_ref()==null and ferry.get_node_or_null("Saddle")!=null,"remote ferry body freed; saddle collision untouched")
 expect(tarn.bird==null and attendant.get_child_count()==0,"pond and station release actual imported meshes")
 hero.position=Vector3(0,0,1);camera.position=hero.position;camera.look_at(ferry.global_position,Vector3.FORWARD);ferry._process(.5);flock._process(.5);tarn._process(.5);shop._process(.5)
 expect(is_instance_valid(ferry.body) and flock.birds[0].node.has_meta("penguin_skeleton") and is_instance_valid(tarn.bird) and attendant.get_child_count()==1,"local return restores original imported models")
 print("SPECIAL NPC RESULT ",passed,"/",passed+failed)
 host.free();quit(1 if failed>0 else 0)
