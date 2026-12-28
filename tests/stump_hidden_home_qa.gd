extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var house: Node3D=load("res://scripts/props/stump_hidden_home.gd").new().build()
	root.add_child(house)
	for k in 4: await physics_frame
	assert(house.name=="StifflesAndLarryHiddenHome")
	var found:=0
	for n in house.find_children("*","StaticBody3D",true,false): found+=1
	assert(found==6)
	var space:=house.get_world_3d().direct_space_state
	# The narrowest 2.4 m corridor stops at the closed door; nothing else
	# collides between the discovery trail and the doorstep.
	for xi in [-1.2,-.55,0.,.55,1.2]:
		for zi in [1.26,1.8,2.8,3.8,5.2,6.55]:
			var at:=Vector3(xi,.75,zi)
			var shape:=SphereShape3D.new()
			shape.radius=.24
			var q:=PhysicsShapeQueryParameters3D.new()
			q.shape=shape
			q.transform.origin=at
			q.collision_mask=1
			assert(space.intersect_shape(q,1).is_empty(),str(at))
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1,2.1),Vector3(0,1,-2)))
	assert(hit.collider.name=="FrontWall")
	var draw_count:=0
	var bounds:=AABB()
	var opaque_draws:Dictionary={}
	var authored_detail_triangles:Dictionary={}
	for mesh: MeshInstance3D in house.find_children("*","MeshInstance3D",true,false):
		var aabb:=mesh.global_transform*mesh.get_aabb()
		bounds=bounds.merge(aabb) if draw_count>0 else aabb
		draw_count+=1
		var m:Material=mesh.material_override
		if m is StandardMaterial3D and m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
			opaque_draws[m]=int(opaque_draws.get(m,0))+1
			if m.albedo_color in [Color("#d3e7ed"),Color("#9c805f"),Color("#d0b68d")]:
				var triangles:=0
				for surface in mesh.mesh.get_surface_count():
					var arrays:=mesh.mesh.surface_get_arrays(surface)
					triangles+=arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty() else arrays[Mesh.ARRAY_VERTEX].size()/3
				authored_detail_triangles[m.albedo_color]=triangles
	# The art pass introduced three distinct opaque finishes. Each is still
	# one real draw instance, not one per icicle, log end or sign board.
	assert(draw_count<=20,"Current cottage art stays within its material/overlay draw budget")
	assert(opaque_draws.values().all(func(count):return count==1),"Opaque static finishes stay batched")
	assert(authored_detail_triangles=={Color("#d3e7ed"):1176,Color("#9c805f"):1056,Color("#d0b68d"):48},"Exact authored detail triangles retained")
	assert(bounds.position.x>=-8. and bounds.end.x<=8.)
	assert(bounds.position.z>=-5.9 and bounds.end.z<=6.6)
	print("STUMP HOME PASS: ",draw_count," visible pieces; bounds ",bounds,"; six local solid fixtures; clear front corridor")
	house.free()
	quit()
