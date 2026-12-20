extends "res://tests/east_quay_qa.gd"
## Confirm the new visual headwall is not solid and never enters the quay's
## sampled walking envelope. Then reuse Astra's actual two-character walk.
func _clear(shoulder: Node3D, quay) -> bool:
	var shape := game.find_child("CloudDockFracturedHeadwall",true,false) as MeshInstance3D
	if not is_instance_valid(shape) or shape.get_child_count()!=0:
		return false
	var route_checks:=0
	var sample_hits:=0
	var sample_rays:=0
	var av:=shape.mesh.surface_get_arrays(0)
	var indices:PackedInt32Array=av[Mesh.ARRAY_INDEX]
	var vertices:PackedVector3Array=av[Mesh.ARRAY_VERTEX]
	var candidates:=PackedVector3Array()
	for i in range(0,indices.size(),3):
		var a:=vertices[indices[i]]
		var b:=vertices[indices[i+1]]
		var c:=vertices[indices[i+2]]
		if maxf(maxf(a.x,b.x),c.x) < 76.0 or minf(minf(a.x,b.x),c.x) > 149.0: continue
		if maxf(maxf(a.y,b.y),c.y) < 33.28 or minf(minf(a.y,b.y),c.y) > 36.55: continue
		if maxf(maxf(a.z,b.z),c.z) < -77.3 or minf(minf(a.z,b.z),c.z) > -66.5: continue
		candidates.append_array(PackedVector3Array([a,b,c]))
		route_checks+=1
	var path=[Vector2(76.14,-69.79),Vector2(78.9,-69.89),Vector2(83.1,-70.34),Vector2(88.4,-71.30),Vector2(94.1,-71.89),Vector2(101.2,-72.25),Vector2(109.3,-72.66),Vector2(116.1,-73.41),Vector2(123.8,-73.59),Vector2(132.1,-73.28),Vector2(138.5,-72.77),Vector2(144.4,-72.26),Vector2(147.1,-72.12),Vector2(148.6,-72.07)]
	var north=[1.51,1.52,1.76,2.87,3.63,3.12,2.41,2.23,2.81,3.59,3.57,2.93,2.01,.67]
	var south=[1.51,1.63,2.04,2.42,2.69,2.44,2.22,2.36,2.48,2.55,2.45,2.14,1.48,.65]
	for i in path.size()-1:
		var p0:Vector2=path[i]
		var p1:Vector2=path[i+1]
		var count:=ceili(p0.distance_to(p1)/.29)
		for k in count:
			var alpha:=float(k)/count
			var point:=p0.lerp(p1,alpha)
			for lane in 19:
				var signed_offset:=lerpf(-lerpf(north[i],north[i+1],alpha)+.15,lerpf(south[i],south[i+1],alpha)-.15,float(lane)/18.0)
				var floor:=Vector3(point.x,33.28,point.y+signed_offset)
				var ceiling:=floor+Vector3.UP*3.27
				sample_rays+=1
				for j in range(0,candidates.size(),3):
					if Geometry3D.segment_intersects_triangle(floor,ceiling,candidates[j],candidates[j+1],candidates[j+2]) != null:
						sample_hits+=1
						if sample_hits<=12: print("GRANITE_PRISM_HIT ",floor)
						break
	print("GRANITE_ROUTE_PRISM rays=",sample_rays," hits=",sample_hits," candidate_triangles=",route_checks," art_triangles=",indices.size()/3)
	return sample_hits==0 and sample_rays>4000 and super(shoulder,quay)
