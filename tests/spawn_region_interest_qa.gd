extends SceneTree
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("PASS " if ok else "FAIL ",label)
func run()->void:
 var I=load("res://scripts/world/spawn_region_interest.gd")
 var fresh:Dictionary=I.select({},{"kind":"adventure","data":{"fresh":true}},true)
 check(fresh.get("schema")==1 and I.required(fresh.points).is_empty(),"fresh authentic home requires no harbor construction")
 check(I.select({},{"kind":"adventure","data":{"fresh":false}},true).is_empty(),"unknown saved checkpoint fails closed")
 var decision:Dictionary={"stream":true,"positions":[{"at":Vector3(55,32,-58)},{"at":Vector3(65,205,-966)}]}
 var split:Dictionary=I.select(decision,{},true)
 check(I.required(split.points)==[0,3],"two distinct spawn elevations select union only")
 check(I.required(PackedVector3Array([Vector3(65,-195,-966)])).is_empty(),"same horizontal coordinates far below summit select no harbor")
 check(I.required(PackedVector3Array([Vector3(-168.5,172.84,-908.6)]))==[2],"Gloom arrival selects only its real harbor group")
 check(I.select(decision,{},false).is_empty(),"explicit ordinary authoring retains original eager qualification")
 var invalid:Dictionary={"stream":true,"positions":[{"at":Vector3.INF}]}
 check(I.select(invalid,{},true).is_empty(),"invalid actual position cannot admit deferred world")
 check(is_instance_valid(load("res://scripts/main.gd")) and is_instance_valid(load("res://scripts/passenger_dolphin_network.gd")),"production Main and network scripts load")
 print("SPAWN REGION INTEREST ",checks-fails,"/",checks)
 quit(1 if fails else 0)
