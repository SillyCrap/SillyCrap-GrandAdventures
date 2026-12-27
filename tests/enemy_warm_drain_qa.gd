extends SceneTree
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 print("ENEMY WARM DRAIN ", "PASS " if ok else "FAIL ",label)
 checks+=1;failures+=int(not ok)
func wait_until(fn:Callable,seconds:float)->bool:
 var end:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<end:
  if fn.call():return true
  await process_frame
 return fn.call()
func owner()->Node:
 var n:=Node.new();root.add_child(n);return n
func run():
 var stock:Script=load("res://scripts/snow_enemy.gd")
 var e:Script=load(OS.get_environment("ENEMY_DRAIN_CANDIDATE"))
 check(stock.can_instantiate() and e!=null and e.can_instantiate(),"actual stock and staged enemy script compile")
 if failures:quit(1);return
 check(not ResourceLoader.has_cached(stock.EYE_PATH) and not ResourceLoader.has_cached(stock.GENERAL_PATH),"both real original model resources cold at startup")
 var base_owner:=owner()
 stock.prefetch_for(base_owner,true)
 var prior_pending:int=stock._warm_requests.size()
 stock.prefetch_for(base_owner,false);base_owner.queue_free()
 await process_frame
 var done=await wait_until(func():return stock._warm_requests.keys().all(func(p):return ResourceLoader.load_threaded_get_status(p)!=ResourceLoader.THREAD_LOAD_IN_PROGRESS),30.)
 check(done and prior_pending==2 and not stock._warm_requests.is_empty(),"stock retains original engine request leases after last owner exits and workers finish")
 var cleanup:=owner();stock.prefetch_for(cleanup,false);cleanup.queue_free();await process_frame
 check(stock._warm_requests.is_empty() and stock._warm_scenes.is_empty(),"fixture releases baseline requests safely after proving stock gap")
 var first:=owner()
 e.prefetch_for(first,true)
 var active:int=e._warm_requests.size()
 var callbacks:int=process_frame.get_connections().size()
 for i in 4:e.prefetch_for(first,true)
 check(active==2 and e._warm_requests.size()<=2 and process_frame.get_connections().size()==callbacks,"two original requests once, no duplicate heartbeat")
 # Opening ambush can disappear without explicitly calling prefetch_for(false).
 first.queue_free();await process_frame
 var began:=Time.get_ticks_msec()
 check(await wait_until(func():return e._warm_requests.is_empty() and e._warm_users.is_empty(),30.),"last owner scene exits; actual pending leases drained without caller polling")
 var wall:=Time.get_ticks_msec()-began
 check(e._warm_scenes.is_empty(),"no mesh cache retained after last owner's exit")
 var after:int=process_frame.get_connections().size()
 for i in 12:await process_frame
 check(e._warm_requests.is_empty() and e._warm_scenes.is_empty() and process_frame.get_connections().size()==after and after<callbacks,"heartbeat disconnects and never re-requests cold models")
 var second:=owner();var third:=owner()
 e.prefetch_for(second,true);e.prefetch_for(third,true)
 third.queue_free();await process_frame
 check(await wait_until(func():return e._warm_scenes.size()==2,30.),"remaining real approach owner retains both asynchronous authentic scenes")
 check(e._warm_users.size()==1 and e._warm_requests.is_empty(),"only surviving owner remains, no pending requests")
 for big in [false,true]:
  var model:Node3D=e._model_scene(big).instantiate();root.add_child(model)
  check(not model.find_children("*","Skeleton3D",true,false).is_empty() and not model.find_children("*","AnimationPlayer",true,false).is_empty(),"exact original skeleton and animations "+str(big))
  model.queue_free()
 second.queue_free();await process_frame;await process_frame
 check(e._warm_users.is_empty() and e._warm_requests.is_empty() and e._warm_scenes.is_empty(),"last warm owner clears both completed model holds without explicit departure tick")
 # The headless fixture has no game scene but the normal autoload starts
 # wind/storm ambience; stop those actual audio players before laboratory exit.
 for type in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
  for player in root.find_children("*",type,true,false):
   player.stop()
   player.stream=null
 await create_timer(.3).timeout
 print("ENEMY WARM DRAIN actual after-exit worker drain ms ",wall," QA ",checks-failures,"/",checks)
 quit(int(failures>0))
