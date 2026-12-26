extends SceneTree
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("FUEL ", "PASS " if ok else "FAIL ",label)
func run()->void:
	var source=load("res://scripts/quest_gomez_barrel.gd")
	var stage:=Node3D.new();root.add_child(stage)
	var carrier:=Node3D.new();stage.add_child(carrier)
	carrier.position=Vector3(2.2,1.0,0)
	var barrel:=Node3D.new();stage.add_child(barrel)
	var light:=OmniLight3D.new();light.name="WarmLight";light.light_energy=1.4;barrel.add_child(light)
	var wood=source.firewood()
	carrier.add_child(wood)
	var m=wood.find_children("*","MeshInstance3D",true,false)
	check(m.size()>0 and wood.get_meta("fuel_source")==source.WOOD,"authentic original fuel art mounted")
	var before:Vector3=wood.global_position
	source.fuel_throw(wood,stage,barrel)
	for i in 12:await process_frame
	check(is_instance_valid(wood) and wood.get_parent()==stage and wood.global_position.distance_to(before)>.1 and wood.global_position.y>1.0,"same physical carried mesh follows rising fuel arc")
	for i in 28:await process_frame
	check(not is_instance_valid(wood) and light.light_energy>1.4,"fuel consumed only after throw, original light responds")
	for i in 90:await process_frame
	check(absf(light.light_energy-1.4)<.01,"brief warmth restores original performance and lighting")
	print("FUEL RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
