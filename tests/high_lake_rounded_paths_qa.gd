extends SceneTree
func _initialize()->void:
	var M=load("res://scripts/high_lake_market_plan.gd")
	var L=load("res://scripts/high_lake_landform.gd")
	var worst:=0.
	for route in M.SOUTH_JOIN+M.NORTH_JOIN+[L.LAKE_DESCENT]:
		var curve:Array=M.rounded_join(route,.88 if route==L.LAKE_DESCENT else 1.35)
		var max_turn:=0.
		for i in range(1,curve.size()-1):
			var a:Vector3=(curve[i]-curve[i-1]).slide(Vector3.UP).normalized()
			var b:Vector3=(curve[i+1]-curve[i]).slide(Vector3.UP).normalized()
			max_turn=maxf(max_turn,rad_to_deg(a.angle_to(b)))
		worst=maxf(worst,max_turn)
		print("ROUND ROUTE ",route[0]," samples ",curve.size()," max heading deg ",max_turn)
	print("WORST ",worst)
	quit(0 if worst<30.0 else 1)
