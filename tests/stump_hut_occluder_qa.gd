extends SceneTree
var count:=0
var failures:=0
func check(b:bool,label:String):
	count+=1;failures+=int(not b);print("PASS " if b else "FAIL ",label)
func _initialize():run.call_deferred()
func ray_hit(o:ArrayOccluder3D,a:Vector3,b:Vector3)->bool:
	var v:=o.get_vertices()
	var idx:=o.get_indices()
	for i in range(0,idx.size(),3):
		if Geometry3D.segment_intersects_triangle(a,b,v[idx[i]],v[idx[i+1]],v[idx[i+2]])!=null:return true
	return false
func run():
	var s:Script=load("res://scripts/world/stump_house.gd")
	var house:Node3D=s.house()
	root.add_child(house)
	var source:=house.get_node("FixedCobWallOcclusion") as OccluderInstance3D
	check(source!=null and source.occluder is ArrayOccluder3D,"actual house has static engine occlusion hull")
	var o:=source.occluder as ArrayOccluder3D
	check(o.get_indices().size()>100 and o.get_vertices().size()>100,"bounded wall panels, not a sealed volume")
	var door_clear:=true
	for h in [0.4,0.9,1.4,1.8]:
		for x in [-0.49,0.0,0.49]:
			door_clear=door_clear and not ray_hit(o,Vector3(x,h,0),Vector3(x,h,8))
	check(door_clear,"unobstructed original door throughout the standing opening")
	for angle:float in s.WINDOWS:
		var d:Vector3=s.dir(angle);var side:=Vector3(d.z,0,-d.x)
		for offset:float in [-.43,0.0,.43]:
			check(not ray_hit(o,side*offset+Vector3.UP*1.5,d*8+Vector3.UP*1.5+side*offset),"breakable window opening remains unobstructed")
		check(ray_hit(o,Vector3.UP*.5,d*8+Vector3.UP*.5),"opaque sill blocks outside render view")
	var blocked:=0
	for i in 360:
		var d:Vector3=s.dir(deg_to_rad(i))
		blocked+=int(ray_hit(o,Vector3.UP*1.5,d*8+Vector3.UP*1.5))
	check(blocked>220 and blocked<350,"majority of level interior view covered without sealing door/windows")
	print("STUMP OCCLUSION native geometric ",count-failures,"/",count," center radial rays ",blocked,"/360; GPU not measured")
	house.queue_free();await process_frame;quit(int(failures>0))
