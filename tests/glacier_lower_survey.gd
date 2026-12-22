extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var g=load("res://scenes/main.tscn").instantiate();g.force_mobile_budget=true
 root.add_child(g);current_scene=g
 while not g.is_processing() or g.pause==null:await process_frame
 var terrain=g.level.terrain
 var space:=root.world_3d.direct_space_state
 var file:=FileAccess.open("/tmp/glacier-lower-native.csv",FileAccess.WRITE)
 file.store_line("x,z,collision,visual,normal_y,collider")
 var verts:PackedVector3Array=terrain.visual_surface_vertices()
 for z in range(-12,22):
  for x in range(50,92):
   var q:=PhysicsRayQueryParameters3D.create(Vector3(x,65,z),Vector3(x,-10,z),1)
   var h:=space.intersect_ray(q)
   if h.is_empty():continue
   file.store_line("%s,%s,%.4f,%.4f,%.4f,%s"%[x,z,h.position.y,terrain.visual_surface_y(x,z,verts),h.normal.y,str(h.collider.get_path()).replace(",",";")])
 file.close()
 var sample:=FileAccess.open("/tmp/glacier-lower-native-terrain.bin",FileAccess.WRITE)
 sample.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":verts});sample.close()
 print("GLACIER SURVEY DONE")
 g.queue_free();await process_frame;quit()
