extends RefCounted
## The imported bridge's decorative end faces are not a dependable floor.
## Keep the model, but give this one crossing a continuous walk surface and
## side guards. The lower terrace and the river approach stay open.
static func install(terrace: Node3D, bridge: StaticBody3D) -> void:
	if terrace.stairs.is_empty() or not is_instance_valid(bridge):
		return
	var old:StaticBody3D=terrace.stairs[0]
	terrace.remove_child(old)
	old.queue_free()
	# Both roots live under the same level. Use local transforms so the
	# builder can install the tread before the level enters the tree.
	var river_root := bridge.get_parent() as Node3D
	var local_bridge := terrace.transform.affine_inverse() * river_root.transform * bridge.transform
	var center := local_bridge.origin
	var axis := local_bridge.basis.x.slide(Vector3.UP).normalized()
	if axis.x<0.: axis=-axis
	var side:=axis.cross(Vector3.UP)
	var pts:=PackedVector2Array([Vector2(-6.1,4.38),Vector2(-5.6,4.94),Vector2(-4.45,5.48),Vector2(-3.1,5.54),Vector2(-1.4,5.65),Vector2(0.0,5.69),Vector2(1.6,5.49),Vector2(3.0,4.95),Vector2(4.2,4.42),Vector2(5.45,4.05),Vector2(6.6,3.53),Vector2(7.95,3.04)])
	var work:=StaticBody3D.new()
	work.name="EastBridgeWalkSurface"
	terrace.add_child(work)
	terrace.stairs[0]=work
	work.set_meta("stair_target",center+axis*7.95)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boards:=SurfaceTool.new()
	boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size()-1:
		var a:=center+axis*pts[i].x
		var b:=center+axis*pts[i+1].x
		a.y=pts[i].y;b.y=pts[i+1].y
		var half_a:float=1.05 if i==0 else (1.19 if i==pts.size()-2 else 1.48)
		var half_b:float=1.05 if i==pts.size()-2 else (1.19 if i==0 else 1.48)
		var al:=a-side*half_a;var ar:=a+side*half_a
		var bl:=b-side*half_b;var br:=b+side*half_b
		for j in [al,bl,ar,ar,bl,br]:
			st.add_vertex(j)
			if pts[i+1].x<=-4.45 or pts[i].x>=3.0:
				boards.set_uv(Vector2(j.dot(side)*.58,j.dot(axis)*.71))
				boards.add_vertex(j)
		# Keep the original carven span visible; only the join gets timber.
		if pts[i+1].x<=-4.45 or pts[i].x>=3.0:
			for lip in [[al,bl],[br,ar]]:
				var u:Vector3=lip[0]
				var v:Vector3=lip[1]
				for j in [u,v,u-Vector3.UP*.10,u-Vector3.UP*.10,v,v-Vector3.UP*.10]:
					boards.set_uv(Vector2(j.dot(axis)*.70,j.y*.55))
					boards.add_vertex(j)
		if pts[i].x>=-4.45 and pts[i+1].x<=4.21:
			for sign_ in [-1.,1.]:
				var rail_a:Vector3=a+side*sign_*1.48
				var rail_b:Vector3=b+side*sign_*1.48
				var mid:Vector3=(rail_a+rail_b)*.5
				var hull:=ConvexPolygonShape3D.new()
				var vertices:=PackedVector3Array()
				for e in [rail_a,rail_b]:
					for dy in [.02,.84]:
						for offset in [-.072,.072]: vertices.append(e-mid+Vector3.UP*dy+side*offset)
				hull.points=vertices
				var guard:=CollisionShape3D.new()
				guard.name = "VisibleRailGuard%d" % work.get_child_count()
				guard.shape=hull;guard.position=mid
				work.add_child(guard)
	st.generate_normals()
	var m:=st.commit()
	var collider:=CollisionShape3D.new()
	var tris:=m.create_trimesh_shape()
	tris.backface_collision=true
	collider.shape=tris
	work.add_child(collider)
	boards.generate_normals()
	var visual:=MeshInstance3D.new()
	visual.mesh=boards.commit()
	var wood:=StandardMaterial3D.new()
	wood.albedo_texture=Mats.painted("planks")
	wood.albedo_color=Color(.95,.82,.67)
	wood.roughness=.88
	wood.cull_mode=BaseMaterial3D.CULL_DISABLED
	visual.material_override=wood
	work.add_child(visual)
	for child in bridge.get_children():
		if child is CollisionShape3D:
			bridge.remove_child(child)
			child.queue_free()
