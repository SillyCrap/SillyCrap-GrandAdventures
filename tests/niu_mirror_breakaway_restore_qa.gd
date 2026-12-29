extends SceneTree
func _initialize():call_deferred("run")
func run()->void:
	var SITE=load("res://scripts/story/niu_mirror_lantern_site.gd")
	var site=SITE.new();root.add_child(site);site.position=Vector3(1800.,50.,1800.)
	if not site.build():quit(1);return
	await physics_frame;await physics_frame
	var mask=1<<10
	site.set_review_render_lease(mask)
	var house=site.get_node("BoozeShop")
	var body=house.get_node("Body") as StaticBody3D
	var position:Vector3=body.global_position
	var old_shapes=body.find_children("*","CollisionShape3D",true,false).size()
	var old_meshes=house.find_children("*","GeometryInstance3D",true,false).size()
	var old_triangle=0
	for node in house.find_children("*","MeshInstance3D",true,false):
		if node.mesh!=null:
			for surface in node.mesh.get_surface_count():
				old_triangle+=node.mesh.surface_get_array_index_len(surface)/3
	var old_id=body.get_instance_id()
	var debris=site.review_break_building("BoozeShop")
	var checks=0;var passed=0
	checks+=1
	if debris!=null and not site.has_node("BoozeShop"):passed+=1
	print("NIU RESTORE copied isolated source break exists ",debris!=null and not site.has_node("BoozeShop"))
	await process_frame;await physics_frame
	site.review_restore_breakaways();await process_frame;await physics_frame
	var restored=site.get_node_or_null("BoozeShop")
	var new_body=restored.get_node_or_null("Body") as StaticBody3D if is_instance_valid(restored) else null
	var restored_triangles=0
	if is_instance_valid(restored):
		for node in restored.find_children("*","MeshInstance3D",true,false):
			if node.mesh!=null:
				for surface in node.mesh.get_surface_count():restored_triangles+=node.mesh.surface_get_array_index_len(surface)/3
	var ok=is_instance_valid(new_body) and new_body.get_instance_id()!=old_id and new_body.global_position.distance_to(position)<.0001 and new_body.find_children("*","CollisionShape3D",true,false).size()==old_shapes and restored.find_children("*","GeometryInstance3D",true,false).size()==old_meshes and old_triangle==restored_triangles and old_shapes>0 and old_triangle>0
	checks+=1
	if ok:passed+=1
	print("NIU RESTORE actual rebuilt source geometry/collider exact native identity, shapes ",old_shapes," triangles ",old_triangle," -> ",restored_triangles," pass ",ok)
	var private_layer=is_instance_valid(restored) and restored.find_children("*","GeometryInstance3D",true,false).all(func(n):return n.layers==mask)
	checks+=1
	if private_layer:passed+=1
	print("NIU RESTORE rebuilt copy retains owner mask ",private_layer)
	site.release_review_render_lease();site.review_restore_breakaways()
	var repeat=site.get_node_or_null("BoozeShop")==restored and not site.visible and not site.has_node("MirrorBreakaway_BoozeShop") and site.has_node("WestGate") and site.has_node("LanternSquare")
	checks+=1
	if repeat:passed+=1
	print("NIU RESTORE repeat idempotent private hidden untouched central landmarks ",repeat)
	site.queue_free();await process_frame;await physics_frame;SITE.LAND.old=Callable();SITE.LAND._land=null;SITE.LOWER._it=null
	print("NIU RESTORE SUMMARY ",passed,"/",checks)
	quit(0 if passed==checks else 1)
