extends "res://tests/scary_mansion_scope_qa.gd"
## No opaque backing behind clear glass: ray hits real protective pane,
## visual glass is translucent, and the rest use actual parallax shader.
func run()->void:
	var world:=Node3D.new();root.add_child(world)
	var high:=Mountain.new();world.add_child(high);high.build()
	var mansion=load("res://scripts/scary_mansion.gd").install(world,high)
	for i in 4:await physics_frame
	var space:=world.get_world_3d().direct_space_state
	if mansion.clear_window_points.size()<16 or mansion.faux_count<25:
		print("WINDOW VARIETY FAIL ",mansion.clear_window_points.size()," ",mansion.faux_count);quit(2);return
	var glass:MeshInstance3D=mansion.get_node("RealWeatheredViewingGlass")
	var faux:MeshInstance3D=mansion.get_node("ParallaxRoomPanes")
	if glass.material_override.shader.resource_path!="res://shaders/closed_room_glass.gdshader" or faux.material_override.shader.resource_path!="res://shaders/jade_window_room.gdshader":
		print("WINDOW MATERIAL FAIL");quit(3);return
	var tested:=0
	for i in mansion.clear_window_points.size():
		var p:Vector3=mansion.to_global(mansion.clear_window_points[i])
		var n:Vector3=mansion.clear_window_normals[i]
		for y:float in [-1.4,0.,1.4]:
			var q:=p+Vector3.UP*y
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(q-n*.7,q+n*.7,1))
			if hit.is_empty() or str(hit.collider.get_meta("manor_label",""))!="ManorGlass" or absf((hit.position-q).dot(n))>.08:
				print("REAL GLASS FAIL ",i," ",y," ",hit);quit(4);return
			var behind:=PhysicsRayQueryParameters3D.create(q-n*.7,q+n*.7,1,[hit.rid])
			var obstruction:=space.intersect_ray(behind)
			if not obstruction.is_empty():
				print("OPAQUE WALL BEHIND GLASS ",i," ",y," ",obstruction);quit(5);return
			tested+=1
	print("MANSION WINDOW PASS ",mansion.clear_window_points.size()," real glazed protected openings, ",tested," native glass rays, ",mansion.faux_count," weathered furnished parallax bays")
	quit()
