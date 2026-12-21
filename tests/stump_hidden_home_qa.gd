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
	for mesh: MeshInstance3D in house.find_children("*","MeshInstance3D",true,false):
		var aabb:=mesh.global_transform*mesh.get_aabb()
		bounds=bounds.merge(aabb) if draw_count>0 else aabb
		draw_count+=1
	assert(draw_count<=16,"Opaque seams should stay batched")
	assert(bounds.position.x>=-8. and bounds.end.x<=8.)
	assert(bounds.position.z>=-5.9 and bounds.end.z<=6.6)
	print("STUMP HOME PASS: ",draw_count," visible pieces; bounds ",bounds,"; six local solid fixtures; clear front corridor")
	house.free()
	quit()
