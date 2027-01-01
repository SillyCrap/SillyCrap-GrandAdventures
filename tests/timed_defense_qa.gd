extends SceneTree
const DEF := preload("res://scripts/combat/defense.gd")
var checks := 0
var failed := 0

func check(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(message)

func _initialize():run.call_deferred()
func run():
	var foe := Node3D.new()
	root.add_child(foe)
	for who in DEF.PROFILE:
		var d := DEF.new()
		var spec:Array = DEF.PROFILE[who]
		var t:float = (spec[0]+spec[1])*.5
		check(d.begin(who,0.,Vector3.BACK),who+" first tap")
		foe.position=Vector3.BACK
		check(d.receive(who,.01,foe,Vector3.ZERO,-1.)==DEF.Result.MISS,who+" startup exposed")
		foe.position=Vector3.FORWARD
		check(d.receive(who,t,foe,Vector3.ZERO,-1.)==DEF.Result.MISS,who+" rear exposed")
		foe.position=Vector3.RIGHT
		check(d.receive(who,t,foe,Vector3.ZERO,-1.)==DEF.Result.MISS,who+" flank exposed")
		foe.position=Vector3.BACK
		check(d.receive(who,t,foe,Vector3.ZERO,-1.)==DEF.Result.PARRY,who+" early catch")
		check(d.receive(who,t+.015,foe,Vector3.ZERO,-1.)==DEF.Result.MISS,who+" no double catch")
		check(d.can_reply(t+.1) and not d.can_reply(t+.51),who+" bounded answer")
		check(not d.begin(who,t+.1,Vector3.BACK),who+" no mash reset")
		d.clear()
		check(not d.begin(who,.25,Vector3.BACK),who+" interruption keeps cooldown")
		check(d.begin(who,1.,Vector3.BACK),who+" rearm")
		check(d.receive(who,1.+(spec[1]+spec[2])*.5,foe,Vector3.ZERO,-1.)==DEF.Result.BLOCK,who+" late block")
		check(not d.can_reply(1.35),who+" late guard cannot counter")
		d.clear(true)
		check(d.receive(who,0.,foe,Vector3.ZERO,.04)==DEF.Result.MISS,who+" dodge startup")
		check(d.receive(who,0.,foe,Vector3.ZERO,.39)==DEF.Result.SLIP,who+" dodge middle")
		check(d.receive(who,0.,foe,Vector3.ZERO,.85)==DEF.Result.MISS,who+" dodge recovery")
		check(d.weight(1.)==0. and not d.braced(1.),who+" no residual state")
	print("Timed defense ",checks-failed,"/",checks)
	quit(int(failed>0))
