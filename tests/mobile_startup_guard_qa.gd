extends SceneTree
const GUARD=preload("res://scripts/mobile_startup_guard.gd")
const AFTER=preload("res://scripts/after_build.gd")
var count:=0
var passed:=0
var failed:=0
func check(v:bool,key:String)->void:
 if v:passed+=1
 else:failed+=1;printerr("FAIL ",key)
func _initialize():call_deferred("run")
func run():
 check(GUARD.enabled(),"explicit headless recovery mode")
 check(GUARD.previous_stage().is_empty(),"isolated fresh diagnostic")
 GUARD.begin()
 check(GUARD.previous_stage()=="Beginning adventure","initial marker")
 GUARD.mark("Building Lantern Town")
 check(GUARD.previous_stage()=="Building Lantern Town","atomic stage replacement")
 GUARD.mark("Registering mountain scene")
 check(GUARD.previous_stage()=="Registering mountain scene","latest stage")
 AFTER.hold_main_during_construction(true)
 AFTER.do(func():count+=1)
 await process_frame
 await process_frame
 check(count==0 and AFTER._todo.size()==1,"detached construction callback remains held across frames")
 AFTER.hold_main_during_construction(false)
 AFTER.run()
 check(count==1 and AFTER._todo.is_empty(),"callbacks dispatched exactly once at registration")
 AFTER.do(func():count+=1)
 await process_frame
 await process_frame
 check(count==2,"ordinary main thread behavior restored")
 GUARD.complete()
 check(GUARD.previous_stage().is_empty(),"successful startup no failure banner")
 GUARD.mark("ignored after completion")
 check(GUARD.previous_stage().is_empty(),"later scene operations don't alter startup result")
 print("MOBILE STARTUP GUARD QA ",passed,"/",passed+failed)
 quit(0 if failed==0 else 1)
