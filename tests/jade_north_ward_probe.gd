extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var g=load("res://scenes/main.tscn").instantiate();g.force_mobile_budget=true;root.add_child(g);current_scene=g
 while not g.is_processing() or g.pause==null:await process_frame
 var w=g.level.valley.get_node_or_null("JadeNorthWard")
 if not w:printerr("NORTH WARD MISSING");quit(2);return
 var ground=g.level.terrain
 var data:=FileAccess.open("/tmp/jade-north-new-terrain.bin",FileAccess.WRITE)
 data.store_var({"heights":ground.heights,"w":ground.w,"d":ground.d,"floors":ground.floors,"vertices":ground.visual_surface_vertices()});data.close()
 var file:=FileAccess.open("/tmp/jade-north-survey.csv",FileAccess.WRITE);file.store_line("x,z,contact,visible,normal,body")
 var space:=root.world_3d.direct_space_state
 for z in range(-122,-92):
  for x in range(-122,-93):
   var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,-5,z),Vector3(x,-42,z),1))
   if not h.is_empty():file.store_line("%s,%s,%s,%s,%s,%s"%[x,z,h.position.y,ground.visual_surface_y(x,z,ground.visual_surface_vertices()),h.normal.y,h.collider.get_path()])
 file.close()
 print("NORTH WARD PROBE ",w.shops.size()," shops ",w.vendors.size()," vendor positions ",w.rest_spots.size()," rest",w.lane_points)
 for s in w.shops:print("NORTH HOUSE ",s.name," root ",s.position," door ",s.get_meta("door_toe",Vector3.ZERO)," interior ",s.get_meta("interior",Vector3.ZERO))
 g.queue_free();await process_frame;quit()
