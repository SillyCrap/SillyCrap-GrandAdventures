extends SceneTree
var checks:=0
var bad:=0
func c(ok:bool,label:String):
 checks+=1;bad+=int(not ok);print("JADE COLD HINT ", "PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var guide=load("res://scripts/jade_route.gd")
 var hub:Node3D=load("res://scripts/jade_mine_hub.gd").new()
 var mine_script=load("res://scripts/jade_mine.gd");var pet=load("res://tests/jade_cold_hint_probe.gd").new();root.add_child(pet)
 pet.global_position=mine_script.MOUTH
 c("Enter the timber tunnel" in guide.hint(pet,hub),"original immutable outdoor entrance hint before live owner")
 c("Enter the timber tunnel" in guide.hint(pet,null),"original immutable entrance without hub")
 pet.global_position=Vector3(-40,-205,-112)
 c(guide.hint(pet,hub).is_empty(),"deep hint withheld until actual connected native owner")
 c(guide.hint(pet,null).is_empty(),"missing deep hub safely withheld")
 var mine=mine_script.new();hub.mine=mine
 c(guide.hint(pet,hub).is_empty(),"partial actual native hub with no rail routes withheld")
 mine.free();hub.free();pet.queue_free();await process_frame
 print("JADE COLD HINT FINAL ",checks-bad,"/",checks);quit(0 if bad==0 else 1)
