extends SceneTree
## Compare actual authored emitter before/after a threaded detached world phase.
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func make_worker(script,near:bool):
 var container:=Node3D.new()
 container.position=Vector3(-620,283,-480)
 script.updraft(container,Vector3(1,0,.3).normalized(),1.0,near)
 OS.delay_msec(200)
 return container
func detached(script,near:bool):
 var thread:=Thread.new()
 thread.start(make_worker.bind(script,near))
 while thread.is_alive():await process_frame
 var n:Node3D=thread.wait_to_finish()
 check(not n.is_inside_tree(),"worker returned still-detached actual emitter")
 var ash:=n.get_node("CraterAshUpdraft") as CPUParticles3D
 return [n,ash]
func run():
 if "--compare-legacy" in OS.get_cmdline_user_args():
  print("LEGACY BEGIN")
  var old:Array=await detached(load("res://tests/legacy_gloom_storm_particles.gd"),true)
  print("LEGACY emitter active while detached: ",old[1].emitting)
  old[0].free()
  print("LEGACY END")
 var current=load("res://scripts/gloom_storm_particles.gd")
 for near:bool in [true,false]:
  print("PATCHED BEGIN near=",near)
  var item:Array=await detached(current,near)
  var n:Node3D=item[0]
  var ash:CPUParticles3D=item[1]
  check(not ash.emitting,"no CPUParticles preprocess before attachment")
  check(ash.preprocess==11.0 and ash.fixed_fps==30 and ash.amount==(112 if near else 48),"all authored particle quality and preload preserved")
  root.add_child(n)
  await process_frame
  await process_frame
  check(ash.emitting and ash.is_inside_tree(),"actual ash activated after tree entry")
  check(ash.global_position.is_equal_approx(n.position),"actual ash emitter physical world origin")
  n.free()
 print("VOLCANO UPDRAFT TREE QA ",good,"/",good+bad)
 quit(int(bad>0))
