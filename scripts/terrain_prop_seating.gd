extends RefCounted
## Sample actual lower mesh vertices, not just the origin or bounding box.
## Quartile seating keeps bases touching a bank without burying the crown
## on its uphill side. An overlarge cliff step rejects the candidate.

static func supports(mesh:Mesh, fraction:float=.30)->PackedVector3Array:
	var box:=mesh.get_aabb()
	var center:=box.get_center()
	var low:=box.position.y
	var best:=PackedVector3Array()
	var score:=PackedFloat32Array()
	best.resize(13)
	score.resize(13)
	score.fill(INF)
	for i in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(i)
		if arrays.is_empty():continue
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for v:Vector3 in verts:
			var h:=(v.y-low)/maxf(box.size.y,.001)
			if h>fraction:continue
			var planar:=Vector2((v.x-center.x)/maxf(box.size.x,.001),(v.z-center.z)/maxf(box.size.z,.001))
			var dist:=planar.length()
			var band:=clampi(floori((atan2(planar.y,planar.x)+PI)*8.0/TAU),0,7)
			var candidate:=h*.57-dist
			if dist>.15 and candidate<score[band]:
				score[band]=candidate
				best[band]=v
			if dist<.24:
				var quadrant:=8+(1 if planar.x>=0.0 else 0)+(2 if planar.y>=0.0 else 0)
				candidate=h+dist*.43
				if candidate<score[quadrant]:
					score[quadrant]=candidate
					best[quadrant]=v
			if h+dist*.10<score[12]:
				score[12]=h+dist*.10
				best[12]=v
	var out:=PackedVector3Array()
	for i in best.size():
		if is_finite(score[i]):out.append(best[i])
	if out.is_empty():out.append(Vector3(center.x,low,center.z))
	return out

static func fit(base:Transform3D, samples:PackedVector3Array, surface:Callable, embed:float, spread_limit:float, root:=false)->Vector2:
	var adjustments:=PackedFloat32Array()
	for local:Vector3 in samples:
		var p:=base*local
		var y:float=surface.call(Vector2(p.x,p.z))
		if is_finite(y):adjustments.append(y-p.y)
	if adjustments.is_empty():return Vector2(INF,INF)
	adjustments.sort()
	var spread:=adjustments[-1]-adjustments[0]
	if spread>spread_limit:return Vector2(INF,spread)
	# Roots favor the low trunk samples; solid props accept a small
	# amount of bank intersection but preserve the exposed contour.
	var i:=floori(float(adjustments.size()-1)*(.54 if root else .42))
	return Vector2(adjustments[i]-embed,spread)
