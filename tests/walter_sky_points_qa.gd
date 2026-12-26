extends SceneTree
class Hero extends Node3D:
 var roster_dormant:=false
 var controlled:=true
class Host extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 var level=null
 func all_pets()->Array:return pets
 func feel(_at:Vector3,_amount:float,_radius:float)->void:pass
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print("WALTER SKY ","PASS " if ok else "FAIL ",label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var host:=Host.new();host.name="Main";root.add_child(host)
 var hero:=Hero.new();host.add_child(hero);hero.position=Vector3(0,0,400)
 var a:=Camera3D.new();a.far=1000.;a.fov=65.;host.add_child(a);a.current=true
 var vp:=SubViewport.new();vp.size=Vector2i(800,600);vp.world_3d=root.world_3d;host.add_child(vp)
 var b:=Camera3D.new();b.far=1000.;vp.add_child(b);b.current=true;b.rotation.y=PI
 var flock=load("res://scripts/props/flock.gd").new().build(Vector3(0,5,100),[])
 host.add_child(flock);flock.set_process(false)
 var sky=load("res://scripts/sky_life.gd").new().build();host.add_child(sky);sky.set_process(false)
 await process_frame
 host.players=[{"pet":hero,"vp":root}];host.pets=[hero]
 flock._process(.25)
 var pos_before:Vector3=flock.birds[0].node.position
 var time_before:float=flock.next_crash
 check(flock.birds.all(func(e):return e.node.get_child_count()==0),"behind camera all 18 compact rigs stay cold")
 flock._process(.25)
 check(flock.birds[0].node.position.distance_to(pos_before)>.01 and flock.next_crash<time_before,"cold birds still advance boid position and event clock")
 # Test true far formation prefix while both its point arrays and time advance.
 sky._step(.25);var first_count:int=sky.penguins.multimesh.visible_instance_count
 var first_point:Vector3=sky.birds[0]
 var all_count:int=sky.birds.size()
 check(first_count<all_count,"far flock submits only visible portion, not whole world")
 host.players.append({"pet":hero,"vp":vp})
 flock._process(.25)
 check(flock.birds.all(func(e):return e.node.has_meta("penguin_skeleton")),"second camera mounts the authentic rigged Walters")
 sky._step(.25)
 check(sky.penguins.multimesh.visible_instance_count>first_count,"second camera increases visible formation points")
 check(sky.birds.size()==all_count and sky.birds[0].distance_to(first_point)>.01,"formation point identities and clocks continue")
 var ref:WeakRef=weakref(flock.birds[0].node.get_meta("penguin"))
 host.players.pop_back()
 flock._process(.25)
 check(ref.get_ref()==null and flock.birds.size()==18,"leaving all frusta unloads models only")
 hero.position=flock.birds[0].node.global_position
 flock._process(.25)
 check(flock.birds[0].node.has_meta("penguin_skeleton"),"near actor keeps interaction model independent of view")
 hero.position=Vector3(0,0,400)
 check(sky.straggle(Vector3(0,3,80),false) and sky.straggler.full==null,"distant straggler starts as logical point without full Walter")
 hero.position=sky.straggler.node.global_position
 sky._straggler_visual(sky.straggler,host,.2)
 check(is_instance_valid(sky.straggler.full) and is_instance_valid(sky.straggler.wing_cycle),"approach mounts actual straggler skeleton and action")
 print("WALTER SKY SUMMARY ",passed,"/",passed+failed)
 host.free();await process_frame;quit(1 if failed else 0)
