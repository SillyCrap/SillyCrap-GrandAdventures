extends SceneTree
## Exact staged Main code + genuine title viewport. Scoped one-worker
## startup-gate reservation/teardown, not a full second Main campaign build.
var good:=0
var bad:=0
var staged:Script
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("JOIN TITLE ", "PASS " if ok else "FAIL ",label)
func ready_title():
 var title=load("res://scripts/cliffside_title.gd").new()
 root.add_child(title);await process_frame;title.skip_intro()
 return title
func make_main(title,started:bool):
 var m=staged.new()
 m._title_front=title
 m.net=load("res://scripts/net_coop.gd").new()
 m._startup_gate.enable()
 if started:m._startup_gate.start_build()
 return m
func cleanup(m,title):
 if is_instance_valid(m.net):m.net.free()
 if is_instance_valid(m.bubble_world) and not m.bubble_world.is_inside_tree():m.bubble_world.free()
 if is_instance_valid(m.quest_compass) and not m.quest_compass.is_inside_tree():m.quest_compass.free()
 m.free();title.queue_free();await process_frame;await process_frame
func run():
 staged=ResourceLoader.load(OS.get_environment("LAN_JOIN_STAGED_MAIN"),"",ResourceLoader.CACHE_MODE_IGNORE)
 check(staged!=null and staged.can_instantiate(),"exact staged Main source compiles")
 if bad:quit(2);return
 # Actual shell's native release helper is called immediately before its
 # single worker reservation, matching the selected adventure path.
 var title=await ready_title()
 var m=make_main(title,false)
 var view:WeakRef=weakref(title._stage)
 check(is_instance_valid(view.get_ref()) and not m._release_selected_loading_theater(),"unselected title keeps actual live theater")
 check(m.request_title_network_join("127.0.0.1") and m._startup_gate.has_request("join") and m._startup_gate.worker_count==0,"accepted guest connection is queued before worker")
 check(m._release_selected_loading_theater() and title._stage==null and title._loading_caption.visible,"selected join uses actual existing loading view and stops theater")
 await process_frame;await process_frame
 m._startup_gate.start_build()
 check(not is_instance_valid(view.get_ref()) and not title.has_node("PeakTheater") and m._startup_gate.worker_count==1,"actual render target freed, one startup worker reservation")
 check(m.cancel_startup_join() and not m._startup_gate.has_request(),"Back cancels selected join during same worker")
 title.set_menu_active(true)
 check(title.play_button.is_visible_in_tree() and not title._loading_caption.visible and m._startup_gate.worker_count==1,"cancel returns title controls without allocating a second build")
 await cleanup(m,title)
 # A late selection on an already-building ordinary title has the
 # matching deferred release, still uses the same single reservation.
 title=await ready_title();m=make_main(title,true);view=weakref(title._stage)
 check(m.request_title_network_join("127.0.0.1"),"guest join accepted on existing single worker")
 await process_frame;await process_frame
 check(title._stage==null and not is_instance_valid(view.get_ref()) and m._startup_gate.worker_count==1,"late selected join releases real title theater on same worker")
 await cleanup(m,title)
 # Cancellation can occur before that deferred closure processes: the
 # original theater should not be destroyed for the canceled request.
 title=await ready_title();m=make_main(title,true);view=weakref(title._stage)
 check(m.request_title_network_join("127.0.0.1") and m.cancel_startup_join(),"immediate cancel clears deferred selected join")
 title.set_menu_active(true)
 await process_frame;await process_frame
 check(is_instance_valid(view.get_ref()) and title.play_button.is_visible_in_tree() and m._startup_gate.worker_count==1,"canceled deferred release preserves original title and same worker")
 await cleanup(m,title)
 print("JOIN TITLE scope ",good,"/",good+bad)
 quit(int(bad>0))
