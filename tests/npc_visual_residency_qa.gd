extends SceneTree

class Hero extends Node3D:
 var roster_dormant:=false
class MockHost extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 func all_pets()->Array:return pets
var good:=0
var bad:=0
func check(ok:bool,label:String)->void:
 if ok:good+=1
 else:bad+=1
 print("NPC RESIDENCY ", "PASS " if ok else "FAIL ",label)
func _initialize()->void:call_deferred("_go")
func pump(host,manager,condition:Callable,max_seconds:=12.0)->bool:
 var start:=Time.get_ticks_msec()
 while Time.get_ticks_msec()-start<max_seconds*1000:
  manager.tick(host,0.1,true)
  await process_frame
  if condition.call():return true
 return false
func _go()->void:
 var host:=MockHost.new();root.add_child(host)
 var actor_folk=load("res://scripts/folk.gd").new();actor_folk.main=host
 # Do not run the full world Folk._ready in this scoped native resource test.
 var defs:=[["Forest Rat","rat",Vector3.ZERO],["Distant ram","ram",Vector3(0,90,-430)],["Next valley rat","rat",Vector3(0,90,-450)]]
 var actors:Array=[]
 var manager=load("res://scripts/visual_stream.gd").new()
 for row in defs:
  var n=load("res://scripts/npc.gd").new().setup({"name":row[0],"role":"local","model":row[1],"height":1.0,"at":row[2],"voice":"", "stream_visual":true,"vary":false},actor_folk)
  n.set_physics_process(false)
  host.add_child(n);n.set_physics_process(false);actors.append(n)
 var a=actors[0];var b=actors[1];var c=actors[2]
 a.extra["quest_token"]="preserved"
 var identity:int=a.get_instance_id()
 var wardrobe:=[0]
 a.on_visual_ready(func(m):wardrobe[0]+=1;m.set_meta("wardrobe_lease",true))
 check(not a.has_visual() and not b.has_visual() and not c.has_visual(),"all logical actors begin with no imported visual scene")
 check(not ResourceLoader.has_cached(a.visual_path()) and not ResourceLoader.has_cached(b.visual_path()),"neither far nor initial character asset acquired during setup")
 manager.tick(host,0.2,true);await process_frame
 check(manager.report(host).resident==0,"title with no assigned players does not request any character")
 var hero:=Hero.new();host.add_child(hero);hero.position=Vector3(0,0,2);host.pets=[hero];host.players=[{"pet":hero}]
 check(await pump(host,manager,func():return a.has_visual()),"near rat asynchronously becomes resident")
 check(a.has_visual() and a.model.scene_file_path==a.visual_path() and a.anim!=null and a.anim.has_animation("idle"),"original scene and authored animation mounted")
 check(not b.has_visual() and not c.has_visual() and not ResourceLoader.has_cached(b.visual_path()),"far elevated district never instantiates and its distinct source is not loaded")
 check(wardrobe[0]==1 and a.model.has_meta("wardrobe_lease"),"wardrobe recipe attached only on residency")
 var old_model:WeakRef=weakref(a.model)
 var old_mesh:WeakRef
 var nodes:Array=a.model.find_children("*","MeshInstance3D",true,false)
 if not nodes.is_empty():old_mesh=weakref(nodes[0].mesh)
 nodes.clear()
 var old_clock:float=a.clock
 a.clock=27.0
 var hero2:=Hero.new();host.add_child(hero2);hero2.position=Vector3(0,90,-430);host.pets.append(hero2);host.players.append({"pet":hero2})
 check(await pump(host,manager,func():return b.has_visual() and c.has_visual()),"second seat independently loads its two local residents")
 check(a.has_visual(),"P1 visual retained when P2 explores other elevation")
 check(b.model.scene_file_path==b.visual_path() and c.model.scene_file_path==c.visual_path(),"no model substitutions across regions")
 hero.position=hero2.position
 check(await pump(host,manager,func():return not a.has_visual()),"old district root visual actually freed")
 # A second rat still uses its mesh, so shared resource stays resident.
 check(old_model.get_ref()==null and a.get_instance_id()==identity and a.extra.quest_token=="preserved" and a.clock==27.0,"logical identity, state and exact clock remain intact")
 check(c.has_visual(),"same asset stays live for other seat's resident")
 hero.position=Vector3(1000,0,1000);hero2.position=hero.position
 check(await pump(host,manager,func():return not b.has_visual() and not c.has_visual()),"all unused primary visual scenes actually unload")
 await process_frame;await process_frame
 check(old_mesh==null or old_mesh.get_ref()==null,"last visual lease releases the actual shared mesh resource")
 check(not ResourceLoader.has_cached(b.visual_path()),"no permanent packed scene cache for unloaded Ram")
 hero.position=Vector3(0,0,2)
 check(await pump(host,manager,func():return a.has_visual()),"returning to original district reloads authentic model")
 check(a.get_instance_id()==identity and wardrobe[0]==2 and a.model.has_meta("wardrobe_lease"),"return reattaches costume recipe without recreating actor")
 a.extra["opening_story_target"]=Vector3.ZERO;hero.position=Vector3(1000,0,1000)
 manager.tick(host,0.2,true);await process_frame
 check(a.has_visual(),"live story claim prevents eviction")
 a.extra.erase("opening_story_target")
 check(await pump(host,manager,func():return not a.has_visual()),"released story actor returns to residency policy")
 print("NPC RESIDENCY RESULT ",good,"/",good+bad)
 host.free();actor_folk.free();quit(0 if bad==0 else 1)
