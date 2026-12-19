extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	var script=load("res://scripts/high_mountain.gd")
	var h:Node=script.new()
	var trail:Array=[]
	for v in script.get_script_constant_map()["TRAIL"]: trail.append(Vector2(v.x,v.y))
	var choices:Array=[]
	for x in range(-180,-89,3):
		for z in range(-560,-454,3):
			var p:=Vector2(x,z)
			var m:=INF
			for i in range(1,trail.size()):
				m=minf(m,p.distance_to(Geometry2D.get_closest_point_to_segment(p,trail[i-1],trail[i])))
			if m<14 or m>35: continue
			var low:=INF
			var high:=-INF
			var near:=INF
			for dx:float in [-9.,-4.5,0.,4.5,9.]:
				for dz:float in [-7.,-3.5,0.,3.5,7.]:
					var pos:=p+Vector2(dx,dz)
					var y:float=h.height_at(pos.x,pos.y)
					low=minf(low,y)
					high=maxf(high,y)
					for i in range(1,trail.size()):
						near=minf(near,pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,trail[i-1],trail[i])))
			if near<5.2: continue
			choices.append([high-low,p,m,near,(high+low)*0.5])
	choices.sort_custom(func(a,b): return a[0]<b[0])
	for s in choices.slice(0,14):print("VALLEY_GRADE_CANDIDATE ",s)
	h.free()
	quit()
