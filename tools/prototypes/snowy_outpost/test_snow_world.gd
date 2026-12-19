extends SceneTree
const Yard=preload("./snow_outpost_yard.gd")
func _initialize()->void: run.call_deferred()
func run()->void:
	var yard:=Yard.new()
	root.add_child(yard)
	var a:=CharacterBody3D.new()
	var b:=CharacterBody3D.new()
	root.add_child(a)
	root.add_child(b)
	yard.heroes.assign([a,b])
	yard.set_physics_process(false)
	var hits:Array[int]=[]
	yard.rebuilt.connect(func(i:int):hits.append(i))
	var max_marks:=0
	for i in 165:
		var p:=yard.state.spot
		for actor in [a,b]:
			actor.global_position=Vector3(p.x-0.57,0,p.y)
			actor.velocity=Vector3(2,0,0)
		yard._physics_process(1.0/60.0)
		var n:=0
		for mark in yard.trail_marks:
			if mark.visible: n+=1
		max_marks=maxi(max_marks,n)
	print("SNOW_WORLD_TEST deposit_signals=",hits," marks_seen=",max_marks," shared=",yard.state.rebuilds==1)
	quit(0 if hits==[1] and max_marks>0 and yard.state.rebuilds==1 else 3)
