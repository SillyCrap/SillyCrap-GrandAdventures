extends SceneTree
class Hero extends Node3D:
 var roster_dormant:=false
class TestHost extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 func all_pets()->Array:return pets
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 print("NPC VISUAL DRAIN ", "PASS " if ok else "FAIL ",label)
 checks+=1;failures+=int(not ok)
func wait_until(fn:Callable,seconds:float)->bool:
 var end:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<end:
  if fn.call():return true
  await process_frame
 return fn.call()
func make_host(models:Array)->Dictionary:
 var host:=TestHost.new();root.add_child(host)
 var folk=load("res://scripts/folk.gd").new();folk.main=host
 var hero:=Hero.new();host.add_child(hero);host.players=[{"pet":hero}];host.pets=[hero]
 var actors:Array=[]
 for model in models:
  var professor:bool=model=="professor"
  var def={"name":"Actual Professor Chan" if professor else "Audit "+model,"role":"dimension_guide" if professor else "local","model":"professor_chan_temporal_molter_face_fidget" if professor else model,"model_ext":"gltf" if professor else "glb","height":1.65 if professor else 1.,"at":Vector3(0.2*actors.size(),0,0),"voice":"","stream_visual":true,"vary":false}
  var npc=load("res://scripts/npc.gd").new().setup(def,folk)
  host.add_child(npc);npc.set_physics_process(false);actors.append(npc)
 return {"host":host,"folk":folk,"hero":hero,"actors":actors}
func tune(m,limit:=2):
 m._budget_left=INF;m.request_limit=limit
func run():
 var stock:Script=load("res://scripts/visual_stream.gd")
 var s:Script=load(OS.get_environment("NPC_DRAIN_CANDIDATE"))
 check(stock.can_instantiate() and s!=null and s.can_instantiate(),"actual stock and staged manager parse")
 if failures:quit(1);return
 var baseline:=make_host(["professor"])
 var before=stock.new();tune(before,1)
 var professor:String=baseline.actors[0].visual_path()
 check(professor.ends_with("professor_chan_temporal_molter_face_fidget.gltf") and not ResourceLoader.has_cached(professor),"exact authentic Professor path initially cold")
 before.tick(baseline.host,.016,true)
 check(before.requests.has(professor),"actual stock manager requests Professor from near actor")
 baseline.host.free();baseline.folk.free()
 check(await wait_until(func():return ResourceLoader.load_threaded_get_status(professor)!=ResourceLoader.THREAD_LOAD_IN_PROGRESS,30.) and before.requests.has(professor),"stock retains completed unclaimed loader lease after its scene leaves")
 ResourceLoader.load_threaded_get(professor);before.requests.clear()
 await process_frame
 var old:=make_host(["professor","rat"])
 var a=s.new();tune(a)
 var rat:String=old.actors[1].visual_path()
 a.tick(old.host,.016,true)
 check(a.requests.size()==2 and s._lease_owner(professor)==a and s._lease_owner(rat)==a,"actual near old scene owns exact two independent loader leases")
 var sibling=s.new();tune(sibling)
 sibling._begin_request(professor,self)
 check(sibling.requests.is_empty() and s._lease_owner(professor)==a and s._lease_owners.size()==2,"other manager cannot duplicate still-active path request")
 old.host.free();old.folk.free()
 check(a.requests.is_empty() and a._closed and s._lease_owners.has(professor) and s._lease_owner(professor)==null and s._lease_owner(rat)==null,"old actual scene exit transfers genuine pending tokens to orphan registry without blocking")
 # Before the next SceneTree process frame, a new world needs the same path.
 var fresh:=make_host(["professor"])
 var b=s.new();tune(b,1)
 var actor=fresh.actors[0]
 var old_id:int=actor.get_instance_id()
 actor.extra.quest_token="persist"
 b.tick(fresh.host,.016,true)
 check(b.requests.has(professor) and s._lease_owner(professor)==b and s._lease_owners.size()==2,"new scene adopts exactly existing Professor token, not duplicate request")
 var end:=Time.get_ticks_msec()+30000
 while not actor.has_visual() and Time.get_ticks_msec()<end:
  b.tick(fresh.host,.016,true);await process_frame
 check(actor.has_visual() and actor.model.scene_file_path==professor and not actor.model.find_children("*","Skeleton3D",true,false).is_empty() and actor.anim!=null,"new world mounts original authentic Professor model and rig")
 check(actor.get_instance_id()==old_id and actor.extra.quest_token=="persist" and b.mounted==1 and b.requests.is_empty(),"same new logical actor state survives exactly one visual mount")
 check(await wait_until(func():return s._lease_owners.is_empty(),30.) and ResourceLoader.load_threaded_get_status(professor)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE and ResourceLoader.load_threaded_get_status(rat)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"transferred consumed once, unrelated rat orphan drained without active tick or stale owner")
 var after:int=process_frame.get_connections().size()
 for i in 8:await process_frame
 check(s._lease_owners.is_empty() and process_frame.get_connections().size()==after,"heartbeat ends without re-request")
 var model_ref:WeakRef=weakref(actor.model)
 fresh.hero.position=Vector3(1000,0,1000)
 b.tick(fresh.host,.2,true);await process_frame;await process_frame
 check(not actor.has_visual() and model_ref.get_ref()==null and actor.get_instance_id()==old_id and actor.extra.quest_token=="persist","normal release still frees actual visual, not identity")
 # A no-replacement world exits with another genuinely in-flight request.
 fresh.hero.position=Vector3.ZERO
 b.tick(fresh.host,.016,true)
 check(b.requests.has(professor),"returning requests authentic Professor normally")
 fresh.host.free();fresh.folk.free()
 var drain:=Time.get_ticks_msec()
 check(await wait_until(func():return s._lease_owners.is_empty(),30.) and b.requests.is_empty() and ResourceLoader.load_threaded_get_status(professor)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"last world teardown drains genuine request and does not retain manager or resources")
 print("NPC VISUAL DRAIN cleanup ms ",Time.get_ticks_msec()-drain)
 for type in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
  for player in root.find_children("*",type,true,false):
   player.stop();player.stream=null
 await create_timer(.3).timeout
 print("NPC VISUAL DRAIN QA ",checks-failures,"/",checks)
 quit(int(failures>0))
