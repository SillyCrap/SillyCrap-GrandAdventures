extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var hall:=load("res://dungeons/hall_of_mirrors.tscn").instantiate() as Node3D
	root.add_child(hall)
	await physics_frame
	var states:Array=[]
	for a:int in range(4):
		for b:int in range(4):
			for c:int in range(4):
				for d:int in range(4):
					var angles:Array[int]=[a,b,c,d]
					hall._angles=angles;hall._open=false
					for i:int in range(4):hall._mirrors[i].rotation.y=float(angles[i])*PI/4.0
					hall._trace_dirty=3
					for t:int in range(5):await physics_frame
					if hall._lit[0] and hall._lit[1]:states.append(angles.duplicate())
	print("SOLVED STATES ",states," count ",states.size())
	quit(0 if states==[[3,1,1,1]] else 1)
