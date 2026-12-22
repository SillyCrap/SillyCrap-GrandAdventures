extends SceneTree
## Compare actual generated native heightmap + concave collision before and
## after the safe public-mine refit optimization. Same graded mountain.
var failures:=0
const APPROACH:=Rect2(-179.,-811.,34.,68.)
const SHIFT:=Vector3(1200.,0.,0.)

func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print("MINE CARVE ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func ground(high,heights:PackedFloat32Array)->void:
	var body:=StaticBody3D.new();body.name="Ground"
	var shape:=HeightMapShape3D.new()
	shape.map_width=high.w;shape.map_depth=high.d;shape.map_data=heights
	var collision:=CollisionShape3D.new();collision.shape=shape
	collision.scale=Vector3(high.STEP,1.,high.STEP)
	body.position=Vector3((high.X0+high.X1)*.5,0.,(high.Z0+high.Z1)*.5)
	body.add_child(collision);high.add_child(body)

func outside_faces(high)->PackedVector3Array:
	var rock:Node3D=high.get_node("RockAroundMine")
	var shape:ConcavePolygonShape3D=rock.get_child(0).shape
	var faces:=shape.get_faces()
	var outside:=PackedVector3Array()
	for i in range(0,faces.size(),3):
		var mid:Vector3=(faces[i]+faces[i+1]+faces[i+2])/3.
		if not APPROACH.grow(6.).has_point(Vector2(mid.x,mid.z)):
			outside.append(faces[i]);outside.append(faces[i+1]);outside.append(faces[i+2])
	return outside

func run()->void:
	var high_script=load("res://scripts/high_mountain.gd")
	var old=high_script.new()
	var fresh=high_script.new()
	root.add_child(old);root.add_child(fresh);fresh.position=SHIFT
	old.w=int((old.X1-old.X0)/old.STEP)+1
	old.d=int((old.Z1-old.Z0)/old.STEP)+1
	old.heights.resize(old.w*old.d)
	for j in old.d:
		for i in old.w:
			old.heights[j*old.w+i]=old.height_at(old.X0+i*old.STEP,old.Z0+j*old.STEP)
	fresh.w=old.w;fresh.d=old.d;fresh.heights=old.heights
	var before_surface:Array=old._mesh()
	var originals:PackedVector3Array=before_surface[Mesh.ARRAY_VERTEX]
	var after_surface:Array=before_surface.duplicate(true)
	var bores=load("res://scripts/jade_bores.gd")
	var before:PackedFloat32Array=bores.carve(old,before_surface,false)
	var after:PackedFloat32Array=bores.carve(fresh,after_surface)
	var restored:=0
	var bad:=0
	for i in before.size():
		if is_nan(before[i]) and not is_nan(after[i]):
			restored+=1
			if not APPROACH.has_point(Vector2(originals[i].x,originals[i].z)):bad+=1
		elif not is_nan(before[i]) and (is_nan(after[i]) or before[i]!=after[i]):
			bad+=1
	check(restored>0 and bad==0,"%d unnecessary masked terrain vertices restored; zero new holes/outside edits"%restored)
	var before_indices:PackedInt32Array=before_surface[Mesh.ARRAY_INDEX]
	var after_indices:PackedInt32Array=after_surface[Mesh.ARRAY_INDEX]
	var previous:Dictionary={}
	for i in range(0,before_indices.size(),3):
		previous[Vector3i(before_indices[i],before_indices[i+1],before_indices[i+2])]=true
	var restored_triangles:=0
	var closed_air:=0
	for i in range(0,after_indices.size(),3):
		var a:=after_indices[i];var b:=after_indices[i+1];var c:=after_indices[i+2]
		var key:=Vector3i(a,b,c)
		if previous.has(key):
			previous.erase(key)
			continue
		restored_triangles+=1
		var va:=originals[a];var vb:=originals[b];var vc:=originals[c]
		if bores._refit_cuts_air(va,vb,vc,bores._refit_depth((va+vb+vc)/3.)):
			closed_air+=1
	check(restored_triangles>0 and previous.is_empty() and closed_air==0,"%d restored original triangles; zero previously cut air closed or old terrain removed"%restored_triangles)
	var old_faces:=outside_faces(old);var new_faces:=outside_faces(fresh)
	check(old_faces==new_faces and old_faces.size()>0,"all %d native concave faces outside local approach are exactly identical"%old_faces.size())
	ground(old,before);ground(fresh,after)
	await physics_frame;await physics_frame
	var space:=root.get_world_3d().direct_space_state
	var anchors:Array=[bores.DESCENT[0],bores.CLIFF[-1],bores.GLOOM[-1],bores.SECRET.WEST[0],bores.SECRET.EAST[0],
		bores.FALLS.ROCK[0],bores.FALLS.ROCK[-1],bores.FALLS.TRACK[-1],bores.MARKET.PASSAGE[0],bores.MARKET.PASSAGE[-1],
		bores.SOUTH_WET.KNOTS[0],bores.SOUTH_WET.KNOTS[-1]]
	var rays:=0
	var differed:=0
	for p:Vector3 in anchors:
		for ox:float in [-4.,-2.,0.,2.,4.]:
			for oz:float in [-4.,-2.,0.,2.,4.]:
				var at:=p+Vector3(ox,0,oz)
				var q1:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*28.,at-Vector3.UP*28.,1)
				var q2:=PhysicsRayQueryParameters3D.create(at+SHIFT+Vector3.UP*28.,at+SHIFT-Vector3.UP*28.,1)
				var hit1:=space.intersect_ray(q1)
				var hit2:=space.intersect_ray(q2)
				rays+=1
				if hit1.is_empty()!=hit2.is_empty() or (not hit1.is_empty() and absf(hit1.position.y-hit2.position.y)>.075):
					differed+=1
	check(differed==0,"%d actual collision rays around 12 bore portals/stops unchanged (including Falls and secret gates)"%rays)
	old.queue_free();fresh.queue_free();await process_frame
	print("MINE CARVE FAILURES=",failures)
	quit(int(failures>0))
