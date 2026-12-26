extends SceneTree
const H=preload("res://scripts/world/lan_host_handoff.gd")
var count:=0
var failed:=0
var saves:=0
func check(ok:bool,label:String)->void:
	count+=1
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed+=1
func _initialize()->void:
	call_deferred("run")
func write()->bool:
	saves+=1
	return true
func seat(i:int,d:int,remote:=false,leaving:=false)->Dictionary:
	return {"slot":i,"device":d,"remote":remote,"leaving":leaving}
func run()->void:
	check(not H.stage("",[seat(1,0)],5,write),"no missing save")
	check(not H.stage("a",[seat(2,2)],5,write),"no missing host seat")
	check(not H.stage("a",[seat(1,0),seat(2,0)],5,write),"duplicate device")
	check(not H.stage("a",[seat(1,0),seat(3,303,true)],5,write),"remote seat rejected")
	check(not H.stage("a",[seat(1,0),seat(2,1,false,true)],5,write),"leaving seat rejected")
	check(saves==0,"invalid roster never writes")
	check(not H.stage("a",[seat(1,0)],5,func():return false) and not H.pending(),"write failure never reloads")
	check(H.stage("a",[seat(1,0),seat(3,2)],5,write),"valid sparse roster accepted")
	check(H.pending() and not H.stage("a",[seat(1,0)],5,write),"duplicate hosting request blocked")
	var req:=H.take()
	check(req.slot_id=="a" and req.devices==[0,-2,2] and req.host and not req.fresh,"same save, exact roster, title host flags")
	check(not H.pending() and H.take().is_empty(),"one shot")
	check(H.stage("a",[seat(1,-1)],5,write),"solo keyboard")
	check(H.take().devices==[-1],"no phantom seats")
	check(H.stage("a",[seat(1,0),seat(2,1),seat(3,2),seat(4,3),seat(5,4)],5,write),"full local roster")
	check(H.take().devices==[0,1,2,3,4],"five exact seats")
	check(H.stage("a",[seat(1,-1),seat(2,-1)],5,write),"existing shared keyboard")
	H.cancel()
	check(not H.pending(),"failed scene reload cancellation")
	print("LAN HOST HANDOFF QA ",count-failed,"/",count)
	quit(0 if failed==0 else 1)
